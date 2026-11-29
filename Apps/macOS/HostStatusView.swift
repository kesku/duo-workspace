import SwiftUI

struct HostStatusView: View {
    let status: String
    let sharing: Bool
    let canShare: Bool
    let toggleSharing: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Text(status).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            Button(sharing ? "Stop sharing" : "Start sharing", action: toggleSharing)
                .buttonStyle(.borderedProminent)
                .disabled(!canShare)
        }
    }
}
