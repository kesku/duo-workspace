import Foundation
import AppKit
import IOKit
import CoreGraphics
import CoreVideo
import CoreMedia
import DuoCore
import DuoHost

func displays() -> [UInt32] {
    var count: UInt32 = 0
    CGGetOnlineDisplayList(0, nil, &count)
    var identifiers = [UInt32](repeating: 0, count: Int(count))
    CGGetOnlineDisplayList(count, &identifiers, &count)
    return Array(identifiers.prefix(Int(count)))
}

private func clamshell() -> Bool? {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    guard service != 0 else { return nil }
    defer { IOObjectRelease(service) }
    return IORegistryEntryCreateCFProperty(service, "AppleClamshellState" as CFString,
        kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
}

func report(_ values: [String: Any]) {
    do {
        var data = try JSONSerialization.data(withJSONObject: values, options: [.sortedKeys])
        data.append(0x0a)
        FileHandle.standardOutput.write(data)
    } catch {
        FileHandle.standardError.write(Data("Could not encode probe report: \(error.localizedDescription)\n".utf8))
    }
}

private final class ProbeCapture: @unchecked Sendable {
    private let encoder: H264Encoder
    private let queue = DispatchQueue(label: "DuoWorkspace.ProbeEncoding")
    private let lock = NSLock()
    private var frames = 0
    private var encoded = 0
    private var bytes = 0
    private var finished = false

    init() throws {
        encoder = try H264Encoder(width: 1600, height: 1000)
        encoder.onOutput = { [weak self] frame in
            guard let self else { return }
            lock.lock()
            encoded += 1
            bytes += frame.data.count
            lock.unlock()
        }
    }

    func capture(_ buffer: CVPixelBuffer, time: CMTime) {
        queue.sync {
            guard !finished else { return }
            frames += 1
            encoder.encode(buffer, time: time)
        }
    }

    func finish() -> [String: Any] {
        queue.sync {
            finished = true
            encoder.finish()
            lock.lock()
            defer { lock.unlock() }
            return ["stage": "captureResult", "frames": frames, "encodedFrames": encoded,
                    "bytes": bytes, "lidClosed": clamshell() as Any? ?? "unknown"]
        }
    }
}

@main
private struct DuoProbe {
    @MainActor
    static func main() async {
        let args = CommandLine.arguments
        if args.contains("--identity-sample") {
            do { try await DisplayIdentitySample.run(arguments: Array(args.dropFirst())) }
            catch { report(["error": error.localizedDescription]); exit(1) }
            return
        }
        let before = displays()
        report(["stage": "preflight", "screenCapturePermission": CGPreflightScreenCaptureAccess(),
                "inputPermission": AXIsProcessTrusted(), "virtualAPI": VirtualDisplayHandle.isAvailable,
                "displayCount": before.count, "lidClosed": clamshell() as Any? ?? "unknown"])
        if args.contains("--request-capture") {
            report(["stage": "permissionRequest", "granted": CGRequestScreenCaptureAccess()])
        }
        var handle: VirtualDisplayHandle?
        if args.contains("--virtual") {
            do {
                let display = try VirtualDisplayHandle()
                handle = display
                await observeDisplay(display.displayID, present: true, timeout: 1)
                let mode = CGDisplayCopyDisplayMode(display.displayID)
                report(["stage": "virtualCreated", "displayID": display.displayID,
                        "listed": displays().contains(display.displayID),
                        "width": CGDisplayPixelsWide(display.displayID), "height": CGDisplayPixelsHigh(display.displayID),
                        "pixelWidth": mode?.pixelWidth ?? 0, "pixelHeight": mode?.pixelHeight ?? 0])
            } catch { report(["stage": "virtualFailed", "error": error.localizedDescription]) }
        }
        var duration = 6.0
        if let index = args.firstIndex(of: "--seconds"), args.count > index + 1,
           let seconds = Double(args[index + 1]), seconds.isFinite {
            duration = min(120, max(1, seconds))
        }
        if args.contains("--capture") {
            await capture(displayID: handle?.displayID ?? CGMainDisplayID(), duration: duration)
        }
        let removed = handle?.displayID
        handle?.close()
        handle = nil
        if let removed { await observeDisplay(removed, present: false, timeout: 3) }
        let after = displays()
        report(["stage": "cleanup", "displayCount": after.count,
                "originalDisplaysRetained": Set(before).isSubset(of: Set(after))])
    }

    @MainActor
    private static func capture(displayID: CGDirectDisplayID, duration: Double) async {
        let capture = CaptureEngine()
        do {
            let collector = try ProbeCapture()
            capture.onFrame = { collector.capture($0, time: $1) }
            capture.onError = { report(["stage": "captureError", "error": $0.message, "domain": $0.domain, "code": $0.code]) }
            let startup = Task { try await capture.start(displayID: displayID) }
            let deadline = Task {
                do { try await Task.sleep(for: .seconds(10)) } catch { return }
                await capture.stop()
            }
            do {
                try await startup.value
                report(["stage": "captureStarted"])
            } catch { report(["stage": "captureDenied", "error": error.localizedDescription]) }
            deadline.cancel()
            try? await Task.sleep(for: .seconds(duration))
            await capture.stop()
            report(collector.finish())
        } catch { report(["stage": "encoderError", "error": error.localizedDescription]) }
    }

    @MainActor
    private static func observeDisplay(_ identifier: CGDirectDisplayID, present: Bool, timeout: Double) async {
        // WindowServer publishes display changes asynchronously without a completion callback.
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        while displays().contains(identifier) != present, ProcessInfo.processInfo.systemUptime < deadline {
            do { try await Task.sleep(for: .milliseconds(50)) } catch { return }
        }
    }
}
