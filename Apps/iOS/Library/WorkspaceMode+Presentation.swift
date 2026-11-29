import Foundation
import DuoCore

extension WorkspaceMode {
    var title: LocalizedStringResource {
        switch self {
        case .control: "Control Mac"
        case .extend: "Use as Display"
        case .trackpad: "Trackpad only"
        }
    }
    var symbol: String {
        switch self {
        case .control: "cursorarrow"
        case .extend: "display.2"
        case .trackpad: "rectangle.and.hand.point.up.left"
        }
    }
    var hint: LocalizedStringResource {
        switch self {
        case .control: "Shows and controls the Mac's current desktop"
        case .extend: "Creates a separate workspace on the Mac"
        case .trackpad: "Controls your Mac's pointer and keyboard without video"
        }
    }
}
