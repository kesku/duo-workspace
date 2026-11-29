import SwiftUI
import DuoHost

struct HostDetailView: View {
    let host: HostController
    let page: HostPage

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(page.title).font(.title2.weight(.semibold))
                switch page {
                case .general:
                    HostSection("Sharing") {
                        HostStatusView(status: host.status, sharing: host.sharing, canShare: host.access.isReady) {
                            host.sharing ? host.stop() : host.start()
                        }
                    }
                    HostPreferencesView()
                case .devices: HostDevicesView(host: host)
                case .setup: HostSetupView(host: host)
                }
            }
            .padding(24)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: .separatorColor).opacity(0.35)) }
        .padding([.trailing, .bottom], 10)
        .frame(minWidth: 410)
    }
}
