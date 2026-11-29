import SwiftUI
import ServiceManagement

struct HostPreferencesView: View {
    @AppStorage(DockVisibility.key) private var showInDock = false
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        HostSection("Application") {
                HostToggleRow(title: "Show in Dock", isOn: $showInDock)
                    .onChange(of: showInDock) { _, shown in DockVisibility.apply(shown) }
                HostToggleRow(title: "Open at login", isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { _, enabled in setOpensAtLogin(enabled) }
                if let loginError { Text(loginError).font(.caption).foregroundStyle(.secondary) }
            Divider()
                Text("Duo Workspace Host stays in the menu bar when it isn't in the Dock. Closing its window doesn't stop sharing.")
                    .font(.caption).foregroundStyle(.secondary)
        }
        .toggleStyle(.switch)
    }

    private func setOpensAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = error.localizedDescription
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
