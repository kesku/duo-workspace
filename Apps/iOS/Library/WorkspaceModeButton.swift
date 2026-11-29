import SwiftUI
import DuoCore

struct WorkspaceModeButton: View {
    let mode: WorkspaceMode
    let primary: Bool
    let connect: (WorkspaceMode) -> Void

    var body: some View {
        Button { connect(mode) } label: {
            HStack(spacing: 12) {
                Image(systemName: mode.symbol)
                    .foregroundStyle(primary ? Color.accentColor : .secondary)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(mode.title).fontWeight(primary ? .semibold : .regular)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary).accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(mode.hint))
        .accessibilityIdentifier("workspace.launch.\(mode.rawValue)")
    }
}
