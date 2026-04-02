import Cocoa

class WhipView: NSView {
    let physics = FloggerPhysics(fringeCount: 14, segmentsPerFringe: 16, segmentLength: 9.0)
    let sound = WhipSound()
    private var timer: Timer?
    private var lastTimestamp: TimeInterval = 0
    private var currentMousePosition: CGPoint = .zero
    private var logoImage: NSImage?

    override init(frame: NSRect) {
        super.init(frame: frame)
        loadLogo()
        startTimer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        loadLogo()
        startTimer()
    }

    deinit {
        timer?.invalidate()
    }

    private func loadLogo() {
        if let resourcePath = Bundle.main.resourcePath {
            let logoPath = resourcePath + "/logo.png"
            logoImage = NSImage(contentsOfFile: logoPath)
        }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.current.add(timer!, forMode: .common)
    }

    func updateMousePosition(_ point: CGPoint) {
        guard let window = self.window else { return }
        let windowPoint = window.convertPoint(fromScreen: point)
        currentMousePosition = convert(windowPoint, from: nil)
    }

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = lastTimestamp == 0 ? 1.0 / 60.0 : min(now - lastTimestamp, 1.0 / 30.0)
        lastTimestamp = now

        let shouldCrack = physics.update(dt: CGFloat(dt), cursorPosition: currentMousePosition)
        if shouldCrack {
            sound.playCrack()
        }

        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)

        let cursorPos = currentMousePosition
        let handleLength: CGFloat = physics.handleLength

        // Handle direction from physics (45° base + sway)
        let handleDir = CGPoint(x: cos(physics.handleAngle), y: sin(physics.handleAngle))

        let handleTip = CGPoint(
            x: cursorPos.x + handleDir.x * handleLength,
            y: cursorPos.y + handleDir.y * handleLength
        )

        // Draw handle - thick black rod
        context.setStrokeColor(NSColor(white: 0.1, alpha: 1.0).cgColor)
        context.setLineWidth(5.0)
        context.setLineCap(.round)
        context.beginPath()
        context.move(to: cursorPos)
        context.addLine(to: handleTip)
        context.strokePath()

        // Handle grip wrapping
        context.setStrokeColor(NSColor(white: 0.22, alpha: 1.0).cgColor)
        context.setLineWidth(6.0)
        let gripSegments = 5
        for g in 0..<gripSegments {
            let t1 = CGFloat(g) / CGFloat(gripSegments) * 0.7
            let t2 = t1 + 0.05
            let p1 = CGPoint(x: cursorPos.x + handleDir.x * handleLength * t1,
                             y: cursorPos.y + handleDir.y * handleLength * t1)
            let p2 = CGPoint(x: cursorPos.x + handleDir.x * handleLength * t2,
                             y: cursorPos.y + handleDir.y * handleLength * t2)
            context.beginPath()
            context.move(to: p1)
            context.addLine(to: p2)
            context.strokePath()
        }

        // Draw fringes
        for fringe in physics.fringes {
            let segments = fringe.segments
            guard segments.count >= 2 else { continue }

            // Shadow
            context.setStrokeColor(NSColor.black.withAlphaComponent(0.12).cgColor)
            context.setLineWidth(3.5)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.beginPath()
            context.move(to: CGPoint(x: segments[0].position.x + 1.5, y: segments[0].position.y - 1.5))
            for i in 1..<segments.count {
                context.addLine(to: CGPoint(x: segments[i].position.x + 1.5, y: segments[i].position.y - 1.5))
            }
            context.strokePath()

            // Main fringe strand - tapers from base to tip
            for i in 0..<(segments.count - 1) {
                let t = CGFloat(i) / CGFloat(segments.count - 1)
                let width: CGFloat = 2.5 - t * 1.8 // 2.5 -> 0.7

                // Slight color variation per fringe
                let brightness: CGFloat = 0.06 + CGFloat(abs(fringe.segments.count % 5)) * 0.02
                let color = NSColor(white: brightness, alpha: 1.0)

                context.setStrokeColor(color.cgColor)
                context.setLineWidth(width)
                context.setLineCap(.round)
                context.beginPath()
                context.move(to: segments[i].position)
                context.addLine(to: segments[i + 1].position)
                context.strokePath()
            }

            // Subtle sheen
            context.setStrokeColor(NSColor.white.withAlphaComponent(0.05).cgColor)
            context.setLineWidth(0.5)
            context.beginPath()
            context.move(to: CGPoint(x: segments[0].position.x - 0.5, y: segments[0].position.y + 0.5))
            for i in 1..<segments.count {
                context.addLine(to: CGPoint(x: segments[i].position.x - 0.5, y: segments[i].position.y + 0.5))
            }
            context.strokePath()
        }

        // Draw Anthropic logo at fringe base - on top of fringes
        if let logo = logoImage {
            let logoSize: CGFloat = 16.0
            let logoRect = CGRect(
                x: handleTip.x - logoSize / 2,
                y: handleTip.y - logoSize / 2,
                width: logoSize,
                height: logoSize
            )

            context.saveGState()
            let angle = atan2(handleDir.y, handleDir.x)
            context.translateBy(x: handleTip.x, y: handleTip.y)
            context.rotate(by: angle + .pi / 2)
            context.translateBy(x: -handleTip.x, y: -handleTip.y)

            logo.draw(in: logoRect, from: .zero, operation: .sourceOver, fraction: 0.9)
            context.restoreGState()
        }

        // Small knob at grip end
        context.setFillColor(NSColor(white: 0.15, alpha: 1.0).cgColor)
        context.fillEllipse(in: CGRect(x: cursorPos.x - 4, y: cursorPos.y - 4, width: 8, height: 8))
    }
}
