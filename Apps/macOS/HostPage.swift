import SwiftUI

enum HostPage: String, CaseIterable, Identifiable {
    case general, devices, setup
    var id: Self { self }
    var title: LocalizedStringResource {
        switch self {
        case .general: "General"
        case .devices: "Devices"
        case .setup: "Setup"
        }
    }
    var symbol: String {
        switch self {
        case .general: "slider.horizontal.3"
        case .devices: "iphone.and.arrow.forward"
        case .setup: "gearshape"
        }
    }
}
