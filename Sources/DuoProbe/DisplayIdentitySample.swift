import AppKit
import VirtualDisplayBridge

/// One invocation is one fresh display-owner process. The shell driver reuses serials across invocations.
@MainActor
enum DisplayIdentitySample {
    private struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }

    static func run(arguments: [String]) async throws {
        guard arguments.count == 3, arguments[0] == "--identity-sample",
              let serial = UInt32(arguments[1]),
              ["left", "right", "observe"].contains(arguments[2]) else {
            throw Failure("Expected --identity-sample SERIAL left|right|observe")
        }
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApp.finishLaunching()
        let main = CGMainDisplayID()
        let original = CGDisplayBounds(main)
        guard main != 0, NSScreen.screens.count == 1, let originalScreen = NSScreen.screens.first, !original.isEmpty else {
            throw Failure("Run with one active Mac display and no other virtual displays.")
        }

        let originalFrame = originalScreen.frame
        var id: CGDirectDisplayID = 0
        let created = serial == 0 ? DuoCreateAdaptiveDisplay(800, 600, 1, &id) : DuoCreateDisplayWithSerial(800, 600, 1, serial, &id)
        guard let handle = created else {
            throw Failure("Could not create the test display.")
        }
        var attached = true
        defer { if attached { DuoReleaseVirtualDisplay(handle) } }
        try await wait("Test display never appeared") { CGDisplayIsActive(id) != 0 && CGDisplayBounds(id).width == 800 }
        try await Task.sleep(for: .milliseconds(600))
        record("attached", id)

        if arguments[2] != "observe" {
            let x = arguments[2] == "left" ? Int32(original.minX) - 800 : Int32(original.maxX)
            // Deliberately offset vertically so a default left/right placement cannot count as restoration.
            let y = Int32(original.minY) + 93
            var config: CGDisplayConfigRef?
            guard CGBeginDisplayConfiguration(&config) == .success else { throw Failure("Could not begin arrangement.") }
            guard CGConfigureDisplayOrigin(config, id, x, y) == .success else {
                CGCancelDisplayConfiguration(config)
                throw Failure("Could not arrange test display.")
            }
            let result = CGCompleteDisplayConfiguration(config, .forSession)
            if result == .success {
                try await wait("Requested arrangement was not applied") {
                    CGDisplayBounds(id).origin == CGPoint(x: Int(x), y: Int(y))
                }
                record("arranged", id)
            } else {
                report(["stage": "arrangementUnavailable", "cgError": result.rawValue])
            }
            for (width, height) in [(600, 800), (800, 600)] {
                guard DuoApplyDisplaySize(handle, UInt32(width), UInt32(height), 1) else { throw Failure("Resize failed.") }
                do {
                    try await wait("Display did not adopt test dimensions") {
                        DuoSelectDisplaySize(handle, UInt32(width), UInt32(height), 1) == DuoDisplaySelectionReady
                    }
                    record("resized", id)
                } catch {
                    report(["stage": "resizeUnavailable", "width": width, "height": height])
                    break
                }
            }
        }

        let screen = try await screenForDisplay(id)
        let window = NSWindow(contentRect: .init(x: 0, y: 0, width: 240, height: 160), styleMask: .titled,
                              backing: .buffered, defer: false)
        window.title = "Duo display identity experiment"
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.setFrameOrigin(.init(x: screen.visibleFrame.midX - 120, y: screen.visibleFrame.midY - 80))
        window.orderFrontRegardless()
        try await wait("Probe window did not reach the test display") { window.screen == screen }
        DuoReleaseVirtualDisplay(handle)
        attached = false
        try await wait("Test display remained attached", pumpEvents: false) { !displays().contains(id) }
        let visible = originalFrame.contains(CGPoint(x: window.frame.midX, y: window.frame.midY))
        report(["stage": "detached", "originalLayoutRestored": CGMainDisplayID() == main && CGDisplayBounds(main) == original,
                "windowCenterOnMainAtDetach": visible])
        guard CGMainDisplayID() == main, CGDisplayBounds(main) == original else { throw Failure("Original layout changed.") }
    }

    private static func screenForDisplay(_ id: CGDirectDisplayID) async throws -> NSScreen {
        func match() -> NSScreen? {
            NSScreen.screens.first { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id }
        }
        try await wait("AppKit did not publish the test display") { match() != nil }
        guard let screen = match() else { throw Failure("Test display disappeared.") }
        return screen
    }

    private static func wait(_ message: String, pumpEvents: Bool = true, until predicate: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(4)
        while !predicate() {
            while pumpEvents, let event = NSApp.nextEvent(matching: .any, until: .distantPast, inMode: .default, dequeue: true) { NSApp.sendEvent(event) }
            guard ContinuousClock.now < deadline else { throw Failure(message) }
            try await Task.sleep(for: .milliseconds(80))
        }
    }

    private static func record(_ stage: String, _ id: CGDirectDisplayID) {
        let bounds = CGDisplayBounds(id)
        let uuid = CGDisplayCreateUUIDFromDisplayID(id).takeRetainedValue()
        report(["stage": stage, "uuid": CFUUIDCreateString(nil, uuid) as String,
                "serial": CGDisplaySerialNumber(id), "x": bounds.minX, "y": bounds.minY,
                "width": bounds.width, "height": bounds.height])
    }
}
