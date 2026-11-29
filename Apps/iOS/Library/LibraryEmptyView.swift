import SwiftUI

struct LibraryEmptyView: View {
    let add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "display.2").font(.title).foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Your Mac on Duo").font(.title2.weight(.semibold))
            Text("Control your Mac or add a display. Start sharing in Duo Workspace Host, then add your Mac here.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button("Add Mac", systemImage: "plus", action: add)
                .labelStyle(.titleAndIcon)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("library.empty.add")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 16)
    }
}
