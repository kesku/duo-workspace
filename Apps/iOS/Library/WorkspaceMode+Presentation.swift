import Foundation
import DuoCore

extension WorkspaceMode {
    var title: LocalizedStringResource {
        switch self {
        case .control: "Control Mac"
        case .extend: "Use as Display"
        }
    }
    var symbol: String {
        switch self {
        case .control: "cursorarrow"
        case .extend: "display.2"
        }
    }
    var hint: LocalizedStringResource {
        switch self {
        case .control: "Shows and controls the Mac's current desktop"
        case .extend: "Creates a separate workspace on the Mac"
        }
    }
}
