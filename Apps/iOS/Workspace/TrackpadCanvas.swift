import SwiftUI

struct TrackpadCanvas: View {
    let input: SessionInputController
    let enabled: Bool
    let macName: String
    let showHints: Bool
    var revealControls: (() -> Void)?

    var body: some View {
        ZStack {
            Color(.secondarySystemBackground)
            if enabled {
                VStack(spacing: 12) {
                    Image(systemName: "cursorarrow").font(.largeTitle)
                    Text(macName).font(.title3.weight(.medium))
                    Text("Trackpad only").font(.callout).foregroundStyle(.secondary)
                    if showHints {
                        Text("Slide to move · tap to click").font(.callout)
                        Text("Two fingers to scroll or right-click").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(32)
                .multilineTextAlignment(.center)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            PointerSurface(input: input, enabled: enabled,
                           revealControls: revealControls, accessibleName: "Mac trackpad")
                .accessibilityIdentifier("workspace.trackpad")
        }
    }
}
