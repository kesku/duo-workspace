import SwiftUI

/// Offsets are in viewport points, after magnification.
struct DesktopZoom: Equatable {
    var scale: CGFloat = 1
    var offset: CGSize = .zero

    func adjusted(by magnification: CGFloat, translation: CGSize, in viewport: CGSize, aspect: Double) -> Self {
        let next = min(4, max(1, scale * magnification))
        let bounds = CGRect(origin: .zero, size: viewport)
        guard let image = DesktopTouchGeometry.imageRect(in: bounds, aspect: aspect) else { return Self() }
        let xLimit = max(0, (image.width * next - viewport.width) / 2)
        let yLimit = max(0, (image.height * next - viewport.height) / 2)
        let ratio = next / scale
        return Self(scale: next, offset: CGSize(
            width: min(xLimit, max(-xLimit, offset.width * ratio + translation.width)),
            height: min(yLimit, max(-yLimit, offset.height * ratio + translation.height))))
    }
}

/// The adjustment surface owns its gestures. Finishing returns touch to the Mac.
struct DesktopZoomAdjustment: View {
    @Binding var zoom: DesktopZoom
    let aspect: Double
    let size: CGSize
    let finish: () -> Void
    @State private var origin: DesktopZoom?

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(MagnifyGesture().simultaneously(with: DragGesture(minimumDistance: 0))
                .onChanged { value in
                    let start = origin ?? zoom
                    origin = start
                    zoom = start.adjusted(by: value.first?.magnification ?? 1,
                                          translation: value.second?.translation ?? .zero, in: size, aspect: aspect)
                }
                .onEnded { _ in origin = nil })
            .accessibilityElement()
            .accessibilityLabel("Adjust desktop zoom")
            .accessibilityValue(Text(zoom.scale, format: .percent.precision(.fractionLength(0))))
            .accessibilityAdjustableAction { direction in
                zoom = zoom.adjusted(by: direction == .increment ? 1.5 : 1 / 1.5,
                                     translation: .zero, in: size, aspect: aspect)
            }
            .accessibilityScrollAction { edge in
                var delta = CGSize.zero
                switch edge {
                case .top: delta.height = size.height / 2
                case .bottom: delta.height = -size.height / 2
                case .leading: delta.width = size.width / 2
                case .trailing: delta.width = -size.width / 2
                }
                zoom = zoom.adjusted(by: 1, translation: delta, in: size, aspect: aspect)
            }
            .accessibilityAction(named: "Done", finish)
    }
}

struct DesktopZoomControls: View {
    @Binding var zoom: DesktopZoom
    @Binding var adjusting: Bool
    @Environment(\.layoutDirection) private var direction
    @State private var controlSize = CGSize.zero

    var body: some View {
        GeometryReader { geometry in
            let safe = CGRect(origin: .zero, size: geometry.size).insetBy(dx: 10, dy: 10)
            let position = SessionControlPlacement.frame(in: safe, size: controlSize,
                avoiding: WorkspaceExclusions.rects(in: geometry, direction: direction), trailing: true)
            HStack {
                Button("Fit") { zoom = DesktopZoom(); adjusting = false }
                if adjusting { Button("Done") { adjusting = false } }
            }
            .buttonStyle(.borderedProminent)
            .fixedSize()
            .onGeometryChange(for: CGSize.self) { $0.size } action: { controlSize = $0 }
            .opacity(position == nil ? 0 : 1)
            .allowsHitTesting(position != nil)
            .accessibilityHidden(position == nil)
            .position(x: position?.midX ?? 0, y: position?.midY ?? 0)
        }
    }
}
