import SwiftUI

struct HostSidebar: View {
    @Binding var selection: HostPage?

    var body: some View {
        List(HostPage.allCases, selection: $selection) { page in
            Label { Text(page.title) } icon: { Image(systemName: page.symbol) }
                .tag(page)
                .padding(.vertical, 5)
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development")
                    .font(.caption).foregroundStyle(.secondary)
                    .accessibilityLabel("Version")
                    .accessibilityValue(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development")
                Button("Hide to Menu Bar", action: DockVisibility.hideToMenuBar)
                    .controlSize(.small)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 240)
    }
}
