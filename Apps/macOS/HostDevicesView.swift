import SwiftUI
import DuoHost

struct HostDevicesView: View {
    let host: HostController

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PairingApprovalSection(access: host.access)
            PairingSection(host: host)
            DeviceAccessSection(access: host.access)
        }
    }
}
