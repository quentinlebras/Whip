import Foundation
import CoreGraphics

struct RopeSegment {
    var position: CGPoint
    var previousPosition: CGPoint
    var pinned: Bool = false
}

class FringeRope {
    var segments: [RopeSegment] = []
    let segmentLength: CGFloat
    let damping: CGFloat
    let spreadAngle: CGFloat // angle offset from handle direction

    init(segmentCount: Int, segmentLength: CGFloat, damping: CGFloat, spreadAngle: CGFloat, origin: CGPoint) {
        self.segmentLength = segmentLength
        self.damping = damping
        self.spreadAngle = spreadAngle

        for i in 0..<segmentCount {
            let pos = CGPoint(x: origin.x, y: origin.y - CGFloat(i) * segmentLength)
            segments.append(RopeSegment(position: pos, previousPosition: pos, pinned: i == 0))
        }
    }

    func update(dt: CGFloat, gravity: CGFloat, anchorPosition: CGPoint) {
        segments[0].position = anchorPosition
        segments[0].previousPosition = anchorPosition

        for i in 1..<segments.count {
            let current = segments[i].position
            let previous = segments[i].previousPosition

            var velocity = CGPoint(
                x: (current.x - previous.x) * damping,
                y: (current.y - previous.y) * damping
            )

            // Gravity pulls down (negative Y in view coords)
            velocity.y -= gravity * dt * dt

            segments[i].previousPosition = current
            segments[i].position = CGPoint(
                x: current.x + velocity.x,
                y: current.y + velocity.y
            )
        }

        // Distance constraints
        for _ in 0..<6 {
            for i in 0..<(segments.count - 1) {
                let a = segments[i].position
                let b = segments[i + 1].position

                let dx = b.x - a.x
                let dy = b.y - a.y
                let distance = sqrt(dx * dx + dy * dy)
                guard distance > 0 else { continue }

                let diff = (distance - segmentLength) / distance
                let offsetX = dx * diff * 0.5
                let offsetY = dy * diff * 0.5

                if !segments[i].pinned {
                    segments[i].position.x += offsetX
                    segments[i].position.y += offsetY
                }
                if !segments[i + 1].pinned {
                    segments[i + 1].position.x -= offsetX
                    segments[i + 1].position.y -= offsetY
                }
            }
        }
    }
}

class FloggerPhysics {
    let fringes: [FringeRope]
    let fringeCount: Int
    let handleLength: CGFloat = 35.0

    // Velocity tracking for sound
    var previousAnchor: CGPoint = .zero
    var velocity: CGPoint = .zero
    var speed: CGFloat = 0
    var peakSpeed: CGFloat = 0
    var wasDecelerating: Bool = false
    var handleAngle: CGFloat = .pi / 4 // 45° base angle

    init(fringeCount: Int = 12, segmentsPerFringe: Int = 14, segmentLength: CGFloat = 10.0) {
        self.fringeCount = fringeCount
        var ropes: [FringeRope] = []
        for i in 0..<fringeCount {
            // Each fringe gets its own spread angle, length variation, and damping
            let angle = (CGFloat(i) / CGFloat(fringeCount) - 0.5) * CGFloat.pi * 0.6
            let lengthVariation = segmentLength + CGFloat.random(in: -2.0...2.0)
            let segCountVariation = segmentsPerFringe + Int.random(in: -2...3)
            let dampingVariation = 0.93 + CGFloat.random(in: -0.02...0.02)

            let rope = FringeRope(
                segmentCount: max(8, segCountVariation),
                segmentLength: lengthVariation,
                damping: dampingVariation,
                spreadAngle: angle,
                origin: .zero
            )
            ropes.append(rope)
        }
        self.fringes = ropes
    }

    /// Returns true if a whip crack should play
    func update(dt: CGFloat, cursorPosition: CGPoint) -> Bool {
        let newVelocity = CGPoint(
            x: cursorPosition.x - previousAnchor.x,
            y: cursorPosition.y - previousAnchor.y
        )
        velocity = newVelocity
        let newSpeed = sqrt(velocity.x * velocity.x + velocity.y * velocity.y)

        // Detect crack: was moving fast, now decelerating sharply
        let isDecelerating = newSpeed < speed * 0.4
        let shouldCrack = peakSpeed > 80 && isDecelerating && !wasDecelerating

        if newSpeed > peakSpeed {
            peakSpeed = newSpeed
        }
        if isDecelerating && newSpeed < 8 {
            peakSpeed = 0
        }
        wasDecelerating = isDecelerating

        speed = newSpeed
        previousAnchor = cursorPosition

        // Handle base angle is 45°, tilts slightly with movement
        let baseAngle: CGFloat = .pi / 4
        let tiltAmount: CGFloat = 0.15 // how much velocity affects angle
        let velocityAngle = atan2(velocity.y, velocity.x)
        let blendedSpeed = min(speed / 30.0, 1.0) // normalize speed influence
        let targetAngle = baseAngle + (velocityAngle - baseAngle) * tiltAmount * blendedSpeed
        handleAngle += (targetAngle - handleAngle) * 0.15 // smooth lerp
        let handleDir = CGPoint(x: cos(handleAngle), y: sin(handleAngle))

        // Handle tip is where fringes attach
        let handleTip = CGPoint(
            x: cursorPosition.x + handleDir.x * handleLength,
            y: cursorPosition.y + handleDir.y * handleLength
        )

        // Perpendicular to handle for spreading fringes
        let perpX = -handleDir.y
        let perpY = handleDir.x

        for i in 0..<fringeCount {
            let fringe = fringes[i]

            // Spread fringes in a fan using their individual spread angle
            let spreadAmount = sin(fringe.spreadAngle) * 8.0
            let forwardOffset = (cos(fringe.spreadAngle) - 1.0) * 3.0

            let anchor = CGPoint(
                x: handleTip.x + perpX * spreadAmount + handleDir.x * forwardOffset,
                y: handleTip.y + perpY * spreadAmount + handleDir.y * forwardOffset
            )

            // Each fringe gets slightly different gravity for natural variation
            let gravityVariation: CGFloat = 2200.0 + CGFloat(i % 5) * 80.0
            fringe.update(dt: dt, gravity: gravityVariation, anchorPosition: anchor)
        }

        return shouldCrack
    }
}
