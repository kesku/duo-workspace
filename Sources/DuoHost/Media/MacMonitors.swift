import AppKit
import DuoCore

@MainActor
enum MacMonitors {
    static var available: [MacMonitor] {
        NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
                  let mode = CGDisplayCopyDisplayMode(number.uint32Value),
                  CGDisplayMirrorsDisplay(number.uint32Value) == kCGNullDirectDisplay else { return nil }
            return MacMonitor(id: number.uint32Value, name: screen.localizedName,
                              width: mode.pixelWidth, height: mode.pixelHeight)
        }
    }
}
