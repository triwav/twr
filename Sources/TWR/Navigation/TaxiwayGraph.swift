import CoreGraphics

struct TaxiEdge {
    let fromID: String
    let toID: String
    let cost: CGFloat
}

final class TaxiwayGraph {
    private(set) var nodes: [String: CGPoint] = [:]
    private(set) var adjacency: [String: [TaxiEdge]] = [:]

    func addNode(id: String, point: CGPoint) {
        nodes[id] = point
        adjacency[id, default: []] = []
    }

    func addBidirectionalEdge(from fromID: String, to toID: String) {
        guard let fromPoint = nodes[fromID], let toPoint = nodes[toID] else { return }
        let cost = hypot(toPoint.x - fromPoint.x, toPoint.y - fromPoint.y)
        adjacency[fromID, default: []].append(TaxiEdge(fromID: fromID, toID: toID, cost: cost))
        adjacency[toID, default: []].append(TaxiEdge(fromID: toID, toID: fromID, cost: cost))
    }

    func point(for nodeID: String) -> CGPoint? {
        nodes[nodeID]
    }

    func points(for nodeIDs: [String]) -> [CGPoint] {
        nodeIDs.compactMap { nodes[$0] }
    }

    func shortestPath(from startID: String, to goalID: String) -> [String] {
        guard nodes[startID] != nil, nodes[goalID] != nil else { return [] }
        if startID == goalID { return [startID] }

        var openSet: Set<String> = [startID]
        var cameFrom: [String: String] = [:]
        var gScore: [String: CGFloat] = [startID: 0]
        var fScore: [String: CGFloat] = [startID: heuristic(from: startID, to: goalID)]

        while !openSet.isEmpty {
            let current = openSet.min { (lhs, rhs) in
                fScore[lhs, default: .greatestFiniteMagnitude] < fScore[rhs, default: .greatestFiniteMagnitude]
            }!

            if current == goalID {
                return reconstructPath(cameFrom: cameFrom, current: current)
            }

            openSet.remove(current)
            for edge in adjacency[current, default: []] {
                let tentative = gScore[current, default: .greatestFiniteMagnitude] + edge.cost
                if tentative < gScore[edge.toID, default: .greatestFiniteMagnitude] {
                    cameFrom[edge.toID] = current
                    gScore[edge.toID] = tentative
                    fScore[edge.toID] = tentative + heuristic(from: edge.toID, to: goalID)
                    openSet.insert(edge.toID)
                }
            }
        }

        return []
    }

    private func heuristic(from fromID: String, to toID: String) -> CGFloat {
        guard let fromPoint = nodes[fromID], let toPoint = nodes[toID] else { return .greatestFiniteMagnitude }
        return hypot(toPoint.x - fromPoint.x, toPoint.y - fromPoint.y)
    }

    private func reconstructPath(cameFrom: [String: String], current: String) -> [String] {
        var path: [String] = [current]
        var cursor = current
        while let previous = cameFrom[cursor] {
            path.append(previous)
            cursor = previous
        }
        return path.reversed()
    }
}
