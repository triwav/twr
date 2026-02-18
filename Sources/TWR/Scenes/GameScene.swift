import SpriteKit

final class GameScene: SKScene {
    private let worldNode = SKNode()
    private let actorNode = SKNode()
    private let interfaceNode = SKNode()

    private let graph = TaxiwayGraph()
    private var taxiNodes: [String: TaxiNode] = [:]
    private var aircraftNodes: [AircraftNode] = []
    private var activeMenu: CommandRadialMenuNode?

    private let voiceManager = PilotVoiceManager()
    private var lastUpdateTime: TimeInterval = 0

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.08, green: 0.3, blue: 0.08, alpha: 1)
        setupLayers()
        buildAirportLayout()
        spawnDemoAircraft()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let scenePoint = touch.location(in: self)

        if activeMenu?.handleTouch(scenePoint) == true {
            return
        }

        if let aircraft = aircraft(at: scenePoint) {
            showCommandMenu(for: aircraft, at: scenePoint)
            return
        }

        activeMenu?.dismiss()
        activeMenu = nil
    }

    override func update(_ currentTime: TimeInterval) {
        guard lastUpdateTime > 0 else {
            lastUpdateTime = currentTime
            return
        }

        let dt = currentTime - lastUpdateTime
        lastUpdateTime = currentTime

        for aircraft in aircraftNodes where !aircraft.hasActions() && aircraft.flightStatus == .holding {
            aircraft.metrics.waitTime += dt
        }
    }

    private func setupLayers() {
        worldNode.zPosition = 0
        actorNode.zPosition = 100
        interfaceNode.zPosition = 1_000

        addChild(worldNode)
        addChild(actorNode)
        addChild(interfaceNode)
    }

    private func buildAirportLayout() {
        let runway = SKShapeNode(rectOf: CGSize(width: 500, height: 50), cornerRadius: 2)
        runway.fillColor = SKColor(white: 0.22, alpha: 1)
        runway.strokeColor = SKColor(white: 0.65, alpha: 1)
        runway.lineWidth = 2
        runway.position = CGPoint(x: frame.midX + 80, y: frame.midY + 120)
        runway.zPosition = 1
        worldNode.addChild(runway)

        let holdShortLine = SKShapeNode(rectOf: CGSize(width: 44, height: 6), cornerRadius: 0)
        holdShortLine.fillColor = .yellow
        holdShortLine.strokeColor = .yellow
        holdShortLine.position = CGPoint(x: frame.midX + 150, y: frame.midY + 95)
        holdShortLine.name = "holdShort"
        holdShortLine.zPosition = 4
        worldNode.addChild(holdShortLine)

        let model: [(String, CGPoint)] = [
            ("GATE", CGPoint(x: frame.midX - 180, y: frame.midY - 80)),
            ("A1", CGPoint(x: frame.midX - 100, y: frame.midY - 40)),
            ("A2", CGPoint(x: frame.midX - 20, y: frame.midY + 10)),
            ("A3", CGPoint(x: frame.midX + 60, y: frame.midY + 60)),
            ("HS1", CGPoint(x: frame.midX + 140, y: frame.midY + 95)),
            ("RWY27", CGPoint(x: frame.midX + 210, y: frame.midY + 120))
        ]

        for (nodeID, point) in model {
            graph.addNode(id: nodeID, point: point)
            let node = TaxiNode(nodeID: nodeID, worldPoint: point)
            taxiNodes[nodeID] = node
            worldNode.addChild(node)
        }

        graph.addBidirectionalEdge(from: "GATE", to: "A1")
        graph.addBidirectionalEdge(from: "A1", to: "A2")
        graph.addBidirectionalEdge(from: "A2", to: "A3")
        graph.addBidirectionalEdge(from: "A3", to: "HS1")
        graph.addBidirectionalEdge(from: "HS1", to: "RWY27")

        let routeOrder = ["GATE", "A1", "A2", "A3", "HS1", "RWY27"]
        let routeNodes = routeOrder.compactMap { taxiNodes[$0] }
        TaxiNode.drawPath(connecting: routeNodes, color: .cyan, in: worldNode)
    }

    private func spawnDemoAircraft() {
        let aircraft = AircraftNode(callsign: "DAL122", aircraftType: "B738", destination: "KATL")
        aircraft.position = taxiNodes["GATE"]?.worldPoint ?? CGPoint(x: frame.midX, y: frame.midY)
        aircraft.flightStatus = .prePush
        actorNode.addChild(aircraft)
        aircraftNodes.append(aircraft)
    }

    private func aircraft(at scenePoint: CGPoint) -> AircraftNode? {
        let nodesAtTouch = nodes(at: scenePoint)
        for node in nodesAtTouch {
            if let aircraft = node as? AircraftNode {
                return aircraft
            }
            if let parentAircraft = node.parent as? AircraftNode {
                return parentAircraft
            }
        }
        return nil
    }

    private func showCommandMenu(for aircraft: AircraftNode, at scenePoint: CGPoint) {
        activeMenu?.dismiss()

        let menu = CommandRadialMenuNode(rootOptions: CommandRadialMenuNode.defaultTree()) { [weak self, weak aircraft] commandText in
            guard let self, let aircraft else { return }
            self.execute(commandText, for: aircraft)
        }
        menu.show(at: convert(scenePoint, to: interfaceNode), in: interfaceNode)
        activeMenu = menu
    }

    private func execute(_ commandText: String, for aircraft: AircraftNode) {
        let isExpediteCommand = commandText.uppercased().contains("EXPEDITE")
        aircraft.isExpediting = isExpediteCommand

        let atcText = "\(aircraft.callsign), \(commandText)"
        let readbackText = "\(commandText), \(aircraft.callsign)"

        if commandText.uppercased().contains("TAXI") {
            let routeIDs = graph.shortestPath(from: "GATE", to: "HS1")
            let routeNodes = routeIDs.compactMap { taxiNodes[$0] }
            let routePath = TaxiNode.path(connecting: routeNodes)

            voiceManager.enqueueCommand(
                atcText: atcText,
                pilotReadback: readbackText,
                onPilotReadbackStart: { [weak aircraft] in
                    aircraft?.follow(path: routePath)
                }
            )
            return
        }

        voiceManager.enqueueCommand(atcText: atcText, pilotReadback: readbackText)
    }
}
