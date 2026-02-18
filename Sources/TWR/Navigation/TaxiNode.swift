import SpriteKit

final class TaxiNode: SKShapeNode {
    let nodeID: String
    let worldPoint: CGPoint

    init(nodeID: String, worldPoint: CGPoint, radius: CGFloat = 6.0) {
        self.nodeID = nodeID
        self.worldPoint = worldPoint
        super.init()
        position = worldPoint
        zPosition = 10
        path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
        fillColor = .white
        strokeColor = .clear
        lineWidth = 0
        name = "taxiNode_\(nodeID)"
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func path(connecting nodes: [TaxiNode]) -> CGPath {
        let path = CGMutablePath()
        guard let first = nodes.first else { return path }
        path.move(to: first.worldPoint)
        for node in nodes.dropFirst() {
            path.addLine(to: node.worldPoint)
        }
        return path
    }

    @discardableResult
    static func drawPath(
        connecting nodes: [TaxiNode],
        color: SKColor = .yellow,
        lineWidth: CGFloat = 4.0,
        in parent: SKNode
    ) -> SKShapeNode {
        let shape = SKShapeNode(path: path(connecting: nodes))
        shape.strokeColor = color
        shape.lineWidth = lineWidth
        shape.glowWidth = 1.5
        shape.zPosition = 5
        shape.name = "taxiRoute"
        parent.addChild(shape)
        return shape
    }
}
