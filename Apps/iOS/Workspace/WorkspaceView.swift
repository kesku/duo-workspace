import SwiftUI
import DuoCore

struct WorkspaceView: View {
    let model: SessionModel
    let viewportContext: WorkspaceViewportContext
    var revealControls: (() -> Void)?

    var body: some View {
        ZStack {
            if model.display.mode == .trackpad {
                TrackpadCanvas(input: model.input, enabled: model.canSendInput, macName: model.active?.name ?? "Mac",
                               showHints: model.settings.showHints, revealControls: revealControls)
            } else {
                ZStack {
                    Color.black
                    SampleVideoView(renderer: model.video.renderer, isActive: model.display.viewportContext == viewportContext,
                                    isCurrentContext: { model.display.viewportContext == viewportContext }) {
                        model.display.reportViewport($0, display: $1, context: viewportContext)
                    }
                        .accessibilityHidden(true)
                    PointerSurface(input: model.input, enabled: model.canSendInput,
                                   mode: model.workspacePointerMode, frameAspect: model.video.frameAspect,
                                   nativeTouch: model.nativeTouch,
                                   nativeTouchCancellationID: model.nativeTouch.cancellationID,
                                   doubleTapAction: model.settings.touchDoubleTapAction, revealControls: revealControls,
                                   accessibleName: "Mac desktop pointer")
                }
                .ignoresSafeArea(.container)
            }
            if model.state != .connected { ConnectionOverlay(model: model) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Mac workspace")
    }
}
