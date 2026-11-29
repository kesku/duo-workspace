import SwiftUI
import DuoCore

struct SettingsForm: View {
    @Bindable var settings: AppSettings
    var inSession = false
    var workspaceMode: WorkspaceMode?
    var desktop: DesktopSize?
    var canUpdateDisplayMatch = false
    var updateDisplayMatch: (() -> Void)?
    var nativeTouch: SessionNativeTouch?
    var retryNativeTouch: (() -> Void)?

    var body: some View {
            Form {
                if workspaceMode != .trackpad {
                    Section {
                        DesktopShapePicker(selection: $settings.desktopShape)
                            .disabled(inSession && workspaceMode == .control)
                        DesktopSizingPicker(selection: $settings.desktopSizing)
                            .disabled(inSession && workspaceMode == .control)
                        if inSession, workspaceMode == .extend, settings.desktopSizing == .matchDisplay,
                           settings.desktopShape != .automatic, let updateDisplayMatch {
                            Button("Update display match", systemImage: "arrow.triangle.2.circlepath", action: updateDisplayMatch)
                                .disabled(!canUpdateDisplayMatch)
                        }
                        if let desktop {
                            LabeledContent("Current Mac size", value: "\(desktop.width) × \(desktop.height)")
                        }
                    } header: { Text("Workspace") }
                    footer: {
                        if inSession && workspaceMode == .control {
                            Text("Workspace settings apply to Use as Display. Control Mac keeps your Mac's existing desktop size.")
                        } else {
                            Text("Automatic follows the workspace. Fixed shapes keep the Mac desktop size. Changes apply in Use as Display.")
                        }
                    }
                    Section {
                        AdaptiveFormPicker("Picture quality", selection: $settings.quality) {
                            Text("Efficient").fixedSize(horizontal: false, vertical: true).tag(StreamQuality.efficient)
                            Text("Balanced").fixedSize(horizontal: false, vertical: true).tag(StreamQuality.balanced)
                            Text("Sharp").fixedSize(horizontal: false, vertical: true).tag(StreamQuality.sharp)
                            Text("Maximum detail").fixedSize(horizontal: false, vertical: true).tag(StreamQuality.maximum)
                        }
                    } header: { Text("Display") }
                    footer: {
                        Text(inSession ? "Reconnect to apply picture quality. Maximum detail uses more bandwidth." : "Maximum detail uses more bandwidth.")
                    }
                }
                InputSettingsSection(settings: settings, trackpadOnly: workspaceMode == .trackpad, nativeTouch: nativeTouch, retryNativeTouch: retryNativeTouch)
                Section {
                    Toggle("Reconnect automatically", isOn: $settings.automaticReconnect)
                    Toggle("Keep screen awake", isOn: $settings.keepAwake)
                } header: { Text("Connection") }
                footer: { Text("Reconnect tries up to three times. The screen stays awake only while a workspace is open.") }
                Section {
                    NavigationLink("Keyboard & gestures") { InputGuideView(settings: settings, trackpadOnly: workspaceMode == .trackpad) }
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development")
                    Text("Revoke this device's access in Duo Workspace Host on the Mac.")
                        .font(.footnote).foregroundStyle(.secondary)
                } header: { Text("About") }
            }
        .listSectionSpacing(.custom(16))
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(VisibleSessionNavigationBar())
    }
}
