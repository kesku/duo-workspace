public struct MacMonitor: Codable, Sendable, Equatable, Identifiable {
    public let id: UInt32
    public let name: String
    public let width: Int
    public let height: Int

    public init(id: UInt32, name: String, width: Int, height: Int) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
    }
}

public struct HostStatus: Codable, Sendable {
    public var monitors: [MacMonitor]?
    public var monitorSelectionFinished: Bool?
    public var activeMonitor: UInt32?
    public var capabilities: Capabilities
    public var message: String
    public var captureRestarting: Bool?
    public var workspaceReady: Bool?
    public init(capabilities: Capabilities, message: String, captureRestarting: Bool? = nil, workspaceReady: Bool? = nil) {
        self.capabilities=capabilities; self.message=message; self.captureRestarting=captureRestarting; self.workspaceReady=workspaceReady
    }
}
