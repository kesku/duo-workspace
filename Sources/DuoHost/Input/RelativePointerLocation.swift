import CoreGraphics

enum RelativePointerLocation {
    static func moved(from point: CGPoint, dx: Double, dy: Double, displays: [CGRect]) -> CGPoint {
        guard dx.isFinite, dy.isFinite else { return point }
        let target = CGPoint(x: point.x + dx, y: point.y + dy)
        let candidates = displays.filter { !$0.isEmpty && !$0.isInfinite && !$0.isNull }.map { bounds in
            CGPoint(x: min(bounds.maxX - 1, max(bounds.minX, target.x)),
                    y: min(bounds.maxY - 1, max(bounds.minY, target.y)))
        }
        return candidates.min { hypot($0.x - target.x, $0.y - target.y) < hypot($1.x - target.x, $1.y - target.y) } ?? point
    }
}
