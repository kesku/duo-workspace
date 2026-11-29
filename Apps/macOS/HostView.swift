import SwiftUI
import DuoHost

struct HostView: View {
    let host: HostController
    @State private var selection: HostPage? = .general

    var body: some View {
        NavigationSplitView {
            HostSidebar(selection: $selection)
        } detail: {
            HostDetailView(host: host, page: selection ?? .general)
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: host.access.pending.count) { old, new in
            if new > old { selection = .devices }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            host.refreshPermissions()
        }
    }
}
