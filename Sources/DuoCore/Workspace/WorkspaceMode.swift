public enum WorkspaceMode: String, Codable, CaseIterable, Sendable {
    case control, extend, trackpad
    public var usesVideo: Bool { self != .trackpad }
}
