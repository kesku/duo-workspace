import SwiftUI
import DuoHost

struct HostSetupView: View {
    let host: HostController

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HostSection("Permissions") {
                PermissionRow(title: "Screen recording", detail: "Show this Mac's display on your device.",
                              allowed: host.captureAllowed, action: host.requestCapture)
                PermissionRow(title: "Accessibility", detail: "Control this Mac with your device's pointer and keyboard.",
                              allowed: host.inputAllowed, action: host.requestInput)
            }
            HostSection("Duo Microphone") {
                Text(host.microphone.available ? "Installed. Choose Duo Microphone as the input in your Mac app." : "Install the input device to use your device's microphone on this Mac.")
                Button("Install microphone device", action: host.installMicrophone)
            }
            #if DEBUG
            HostSection("Input test") {
                LabeledContent("Input packets", value: "\(host.receivedInputCount) · \(host.lastInputKind)")
                Text(host.inputDiagnostics).font(.caption).textSelection(.enabled)
                Button("Open input test window") { InputTestWindow.shared.show(displayID: host.activeDisplayID) }
            }
            #endif
        }
    }
}
