import SwiftUI
import DuoCore

struct WorkspaceView: View {
    let model: SessionModel
    let viewportContext: WorkspaceViewportContext
    var revealControls: (() -> Void)?

    var body: some View {
        @Bindable var display = model.display
        ZStack {
            if model.display.mode == .trackpad {
                TrackpadCanvas(input: model.input, enabled: model.canSendInput, macName: model.active?.name ?? "Mac",
                               showHints: model.settings.showHints, revealControls: revealControls)
            } else {
                GeometryReader { geometry in
                    let zoom = display.zoom.adjusted(by: 1, translation: .zero, in: geometry.size, aspect: model.video.frameAspect)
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
                    .scaleEffect(zoom.scale)
                    .offset(zoom.offset)
                    .allowsHitTesting(!display.adjustingZoom)
                    .accessibilityHidden(display.adjustingZoom)
                    if display.adjustingZoom {
                        DesktopZoomAdjustment(zoom: $display.zoom, aspect: model.video.frameAspect, size: geometry.size) {
                            display.adjustingZoom = false
                        }
                    }
                    if display.adjustingZoom || zoom.scale > 1 {
                        DesktopZoomControls(zoom: $display.zoom, adjusting: $display.adjustingZoom)
                    }
                }
                .clipped()
                .contentShape(Rectangle())
                .onChange(of: revealControls != nil) {
                    display.resetZoom()
                }
                .ignoresSafeArea(.container)
            }
            if model.state != .connected { ConnectionOverlay(model: model) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Mac workspace")
    }
}
