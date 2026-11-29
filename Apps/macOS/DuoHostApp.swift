import SwiftUI
import DuoHost

@main
struct DuoHostApp: App {
    @NSApplicationDelegateAdaptor(HostAppDelegate.self) private var delegate
    @State private var host = HostController()
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some Scene {
        Window("Duo Workspace Host", id: "host") {
            HostView(host: host).frame(minWidth: 640, minHeight: 440)
        }
        .defaultSize(width: 820, height: 620)
        .windowResizability(.contentMinSize)
        Settings { SettingsView() }
        MenuBarExtra {
            Text(host.status)
            if let request = host.access.pending.first {
                Button("Approve \"\(request.name)\"…", action: showHost)
            }
            Button(host.sharing ? "Stop Sharing" : "Start Sharing") {
                host.sharing ? host.stop() : host.start()
            }.disabled(!host.access.isReady)
            Divider()
            Button("Open Duo Workspace Host", action: showHost)
            Button("Settings…") { openSettings(); NSApp.activate() }
                .keyboardShortcut(",")
            Divider()
            Button("Quit Duo Workspace") { host.stop(); NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        } label: {
            Image(systemName: "display.2").symbolVariant(host.sharing ? .fill : .none)
                .onChange(of: host.access.pending.count) { old, new in if new > old { showHost() } }
        }
    }

    private func showHost() {
        openWindow(id: "host")
        NSApp.activate()
    }
}
