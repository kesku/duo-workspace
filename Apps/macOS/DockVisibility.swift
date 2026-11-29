import AppKit

@MainActor
enum DockVisibility {
    static let key = "showInDock"

    static var isShown: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? false }

    static func hideToMenuBar() {
        UserDefaults.standard.set(false, forKey: key)
        NSApp.setActivationPolicy(.accessory)
        NSApp.hide(nil)
    }

    static func apply(_ shown: Bool) {
        NSApp.setActivationPolicy(shown ? .regular : .accessory)
        NSApp.activate()
    }
}
