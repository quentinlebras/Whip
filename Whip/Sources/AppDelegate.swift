import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var overlayWindows: [NSWindow] = []
    var whipViews: [WhipView] = []
    var statusItem: NSStatusItem?
    var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupStatusBar()
        setupOverlayWindows()
        setupMouseTracking()
        hideCursor()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.title = "🪢"
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit Whip", action: #selector(quit), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    private func setupOverlayWindows() {
        for screen in NSScreen.screens {
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false,
                screen: screen
            )

            window.level = .statusBar
            window.isOpaque = false
            window.backgroundColor = .clear
            window.ignoresMouseEvents = true
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.hasShadow = false

            let whipView = WhipView(frame: screen.frame)
            window.contentView = whipView

            window.orderFrontRegardless()
            overlayWindows.append(window)
            whipViews.append(whipView)
        }
    }

    private func setupMouseTracking() {
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]) { [weak self] event in
            let screenPoint = NSEvent.mouseLocation
            self?.updateWhipPositions(screenPoint: screenPoint)
        }

        // Also track local events (when our app is focused)
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]) { [weak self] event in
            let screenPoint = NSEvent.mouseLocation
            self?.updateWhipPositions(screenPoint: screenPoint)
            return event
        }
    }

    private func updateWhipPositions(screenPoint: CGPoint) {
        for (index, window) in overlayWindows.enumerated() {
            guard index < whipViews.count else { continue }
            let screen = window.screen ?? NSScreen.main!

            // Check if cursor is on this screen
            if screen.frame.contains(screenPoint) {
                whipViews[index].updateMousePosition(screenPoint)
            }
        }
    }

    private func hideCursor() {
        NSCursor.hide()
        // Re-hide periodically since macOS can unhide it
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            NSCursor.hide()
        }
    }

    @objc private func quit() {
        NSCursor.unhide()
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSCursor.unhide()
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}
