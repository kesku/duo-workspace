import SwiftUI
import DuoCore

struct WorkspaceLaunchActions: View {
    let mode: WorkspaceMode
    let connect: (WorkspaceMode) -> Void
    private var modes: [WorkspaceMode] { [mode] + WorkspaceMode.allCases.filter { $0 != mode } }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(modes, id: \.self) { item in
                WorkspaceModeButton(mode: item, primary: item == mode, connect: connect)
                if item != modes.last { Divider() }
            }
        }
    }
}
