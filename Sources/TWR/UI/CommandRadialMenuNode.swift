import SpriteKit

struct CommandOption {
    let title: String
    let children: [CommandOption]
    let commandText: String?

    init(title: String, children: [CommandOption] = [], commandText: String? = nil) {
        self.title = title
        self.children = children
        self.commandText = commandText
    }
}

final class CommandRadialMenuNode: SKNode {
    typealias CommandSelectionHandler = (String) -> Void

    private struct MenuState {
        let title: String
        let options: [CommandOption]
    }

    private final class MenuButtonNode: SKShapeNode {
        let option: CommandOption

        init(option: CommandOption, radius: CGFloat) {
            self.option = option
            super.init()
            path = CGPath(
                ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2),
                transform: nil
            )
            fillColor = SKColor(white: 0.12, alpha: 0.93)
            strokeColor = .white
            lineWidth = 1.5
            zPosition = 2
            name = "menuButton"

            let label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            label.text = option.title
            label.fontSize = 11
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.numberOfLines = 2
            label.preferredMaxLayoutWidth = radius * 1.7
            label.zPosition = 3
            addChild(label)
        }

        required init?(coder aDecoder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }

    private let rootOptions: [CommandOption]
    private var stack: [MenuState] = []
    private let onCommandSelected: CommandSelectionHandler

    private var buttonNodes: [MenuButtonNode] = []
    private let backgroundNode = SKShapeNode()
    private let titleNode = SKLabelNode(fontNamed: "AvenirNext-Bold")

    init(rootOptions: [CommandOption], onCommandSelected: @escaping CommandSelectionHandler) {
        self.rootOptions = rootOptions
        self.onCommandSelected = onCommandSelected
        super.init()
        isUserInteractionEnabled = false
        zPosition = 10_000
        stack = [MenuState(title: "COMMAND", options: rootOptions)]
        configureBaseNodes()
        rebuildButtons()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(at location: CGPoint, in parent: SKNode) {
        position = location
        if self.parent == nil {
            parent.addChild(self)
        }
    }

    func handleTouch(_ scenePoint: CGPoint) -> Bool {
        guard let scene else { return false }
        let localPoint = convert(scenePoint, from: scene)

        for button in buttonNodes {
            if button.contains(localPoint) || button.frame.contains(localPoint) {
                select(button.option)
                return true
            }
        }

        if backgroundNode.contains(localPoint) || backgroundNode.frame.contains(localPoint) {
            return true
        }

        return false
    }

    func dismiss() {
        removeFromParent()
    }

    private func configureBaseNodes() {
        backgroundNode.path = CGPath(
            ellipseIn: CGRect(x: -140, y: -140, width: 280, height: 280),
            transform: nil
        )
        backgroundNode.fillColor = SKColor(white: 0.08, alpha: 0.82)
        backgroundNode.strokeColor = SKColor(white: 1.0, alpha: 0.2)
        backgroundNode.lineWidth = 2
        backgroundNode.zPosition = 0
        addChild(backgroundNode)

        titleNode.fontSize = 14
        titleNode.horizontalAlignmentMode = .center
        titleNode.verticalAlignmentMode = .center
        titleNode.position = CGPoint(x: 0, y: 0)
        titleNode.zPosition = 4
        addChild(titleNode)
    }

    private func select(_ option: CommandOption) {
        if option.title == "Back" {
            if stack.count > 1 {
                stack.removeLast()
                rebuildButtons()
            }
            return
        }

        if option.children.isEmpty {
            onCommandSelected(option.commandText ?? option.title)
            dismiss()
            return
        }

        stack.append(MenuState(title: option.title, options: option.children))
        rebuildButtons()
    }

    private func rebuildButtons() {
        buttonNodes.forEach { $0.removeFromParent() }
        buttonNodes.removeAll()

        guard var options = stack.last?.options else { return }
        if stack.count > 1 {
            options.append(CommandOption(title: "Back"))
        }

        titleNode.text = stack.last?.title ?? "COMMAND"

        let radius: CGFloat = 95
        let buttonRadius: CGFloat = 30
        let count = max(1, options.count)
        let step = (CGFloat.pi * 2) / CGFloat(count)
        let startAngle = CGFloat.pi / 2

        for (index, option) in options.enumerated() {
            let angle = startAngle - CGFloat(index) * step
            let button = MenuButtonNode(option: option, radius: buttonRadius)
            button.position = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
            addChild(button)
            buttonNodes.append(button)
        }
    }
}

extension CommandRadialMenuNode {
    static func defaultTree() -> [CommandOption] {
        let turnDegreeNodes = [10, 30, 60].map { degrees in
            CommandOption(
                title: "\(degrees) deg",
                children: [
                    CommandOption(title: "Standard", commandText: "TURN \(degrees) STANDARD"),
                    CommandOption(title: "Expedite", commandText: "TURN \(degrees) EXPEDITE")
                ]
            )
        }

        return [
            CommandOption(
                title: "TURN",
                children: [
                    CommandOption(title: "Left", children: turnDegreeNodes.map { makeDirectionNode(direction: "LEFT", source: $0) }),
                    CommandOption(title: "Right", children: turnDegreeNodes.map { makeDirectionNode(direction: "RIGHT", source: $0) })
                ]
            ),
            CommandOption(
                title: "ALTITUDE",
                children: [
                    CommandOption(title: "Maintain", children: altitudeNodes(prefix: "MAINTAIN")),
                    CommandOption(title: "Climb", children: altitudeNodes(prefix: "CLIMB")),
                    CommandOption(title: "Descend", children: altitudeNodes(prefix: "DESCEND"))
                ]
            ),
            CommandOption(
                title: "SPEED",
                children: [
                    CommandOption(title: "Increase", children: speedNodes(prefix: "INCREASE")),
                    CommandOption(title: "Decrease", children: speedNodes(prefix: "DECREASE"))
                ]
            ),
            CommandOption(
                title: "CLEARANCE",
                children: [
                    CommandOption(title: "Pushback", commandText: "CLEARED PUSHBACK"),
                    CommandOption(title: "Taxi", commandText: "TAXI VIA ALPHA"),
                    CommandOption(title: "Line Up & Wait", commandText: "LINE UP AND WAIT"),
                    CommandOption(title: "Cleared Takeoff", commandText: "CLEARED FOR TAKEOFF"),
                    CommandOption(title: "Cleared Land", commandText: "CLEARED TO LAND")
                ]
            )
        ]
    }

    private static func makeDirectionNode(direction: String, source: CommandOption) -> CommandOption {
        let degreesText = source.title.replacingOccurrences(of: " deg", with: "")
        let children = source.children.map { option -> CommandOption in
            let expediteText = option.title == "Expedite" ? " EXPEDITE" : ""
            return CommandOption(
                title: option.title,
                commandText: "TURN \(direction) \(degreesText)\(expediteText)"
            )
        }
        return CommandOption(title: source.title, children: children)
    }

    private static func altitudeNodes(prefix: String) -> [CommandOption] {
        ["FL050", "FL100", "FL180"].map { level in
            CommandOption(title: level, commandText: "\(prefix) \(level)")
        }
    }

    private static func speedNodes(prefix: String) -> [CommandOption] {
        [10, 20, 40].map { knots in
            CommandOption(title: "\(knots) kts", commandText: "\(prefix) \(knots) KNOTS")
        }
    }
}
