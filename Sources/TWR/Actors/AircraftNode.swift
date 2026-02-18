import SpriteKit

enum FlightStatus: String {
    case prePush = "Pre-Push"
    case taxiing = "Taxiing"
    case holding = "Holding"
    case clearedTakeoff = "Cleared_Takeoff"
    case inFlight = "In_Flight"
    case landed = "Landed"
}

struct EfficiencyMetrics {
    var fuelBurn: Double = 0
    var waitTime: TimeInterval = 0
    var passengerComfort: Double = 100
}

final class AircraftNode: SKSpriteNode {
    let callsign: String
    let aircraftType: String
    let destination: String

    var flightStatus: FlightStatus = .prePush
    var metrics = EfficiencyMetrics()

    var standardTurnRateDegPerSecond: CGFloat = 3
    var expeditedTurnRateDegPerSecond: CGFloat = 6
    var baseTaxiSpeedPointsPerSecond: CGFloat = 85
    var expediteSpeedMultiplier: CGFloat = 1.35

    var isExpediting = false {
        didSet {
            if isExpediting {
                metrics.passengerComfort = max(0, metrics.passengerComfort - 2)
            }
        }
    }

    var activeTurnRate: CGFloat {
        isExpediting ? expeditedTurnRateDegPerSecond : standardTurnRateDegPerSecond
    }

    init(callsign: String, aircraftType: String, destination: String) {
        self.callsign = callsign
        self.aircraftType = aircraftType
        self.destination = destination
        let texture = SKTexture(imageNamed: "aircraft")
        super.init(texture: texture, color: .clear, size: CGSize(width: 28, height: 28))
        name = "aircraft_\(callsign)"
        zPosition = 50
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func follow(path: CGPath, completion: (() -> Void)? = nil) {
        let length = path.polylineLength
        let speed = isExpediting ? baseTaxiSpeedPointsPerSecond * expediteSpeedMultiplier : baseTaxiSpeedPointsPerSecond
        let duration = max(0.05, TimeInterval(length / max(1, speed)))
        flightStatus = .taxiing

        let follow = SKAction.follow(path, asOffset: false, orientToPath: true, duration: duration)
        follow.timingMode = .linear
        let done = SKAction.run { [weak self] in
            self?.flightStatus = .holding
            completion?()
        }
        run(.sequence([follow, done]), withKey: "followPath")
    }
}

private extension CGPath {
    var polylineLength: CGFloat {
        let pathPoints = points
        guard pathPoints.count > 1 else { return 0 }
        var total: CGFloat = 0
        for idx in 1..<pathPoints.count {
            let p0 = pathPoints[idx - 1]
            let p1 = pathPoints[idx]
            total += hypot(p1.x - p0.x, p1.y - p0.y)
        }
        return total
    }

    var points: [CGPoint] {
        var collected: [CGPoint] = []
        applyWithBlock { element in
            let e = element.pointee
            switch e.type {
            case .moveToPoint:
                collected.append(e.points[0])
            case .addLineToPoint:
                collected.append(e.points[0])
            case .addQuadCurveToPoint:
                collected.append(e.points[1])
            case .addCurveToPoint:
                collected.append(e.points[2])
            case .closeSubpath:
                if let first = collected.first {
                    collected.append(first)
                }
            @unknown default:
                break
            }
        }
        return collected
    }
}
