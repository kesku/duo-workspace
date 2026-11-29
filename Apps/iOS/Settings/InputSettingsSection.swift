import SwiftUI

struct InputSettingsSection: View {
    @Bindable var settings: AppSettings
    var trackpadOnly = false
    var nativeTouch: SessionNativeTouch?
    var retryNativeTouch: (() -> Void)?

    var body: some View {
        Section {
            if !trackpadOnly { PointerModePicker(settings: settings) }
            if !trackpadOnly, settings.pointerMode == .nativeTouch {
                NativeTouchInfo(session: nativeTouch, retry: retryNativeTouch)
            } else if !trackpadOnly, settings.pointerMode == .direct {
                AdaptiveFormPicker("Double-tap", selection: $settings.touchDoubleTapAction) {
                    ForEach(TouchDoubleTapAction.allCases, id: \.self) { action in
                        Text(action.title).tag(action)
                    }
                }
                .accessibilityIdentifier("input.doubleTap")
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Trackpad speed")
                    Spacer()
                    Text(settings.pointerSpeed, format: .number.precision(.fractionLength(1)))
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                Slider(value: $settings.pointerSpeed, in: 0.5...2, step: 0.1) { Text("Trackpad speed") }
            }
            Toggle("Natural scrolling", isOn: $settings.naturalScrolling)
            Toggle("Show trackpad hints", isOn: $settings.showHints)
        } header: { Text("Input") }
        footer: {
            if !trackpadOnly, settings.pointerMode == .nativeTouch {
                Text("Trackpad speed and scrolling settings apply to the lower tabletop trackpad.")
            } else if !trackpadOnly, settings.pointerMode == .direct {
                Text("Tap the Mac image to click there. Hold to drag. Scroll with two fingers. The tabletop trackpad stays relative.")
            } else if !trackpadOnly {
                Text("Slide one finger to move the pointer. Tap to click. Hold to drag. Scroll with two fingers.")
            }
        }
    }
}
