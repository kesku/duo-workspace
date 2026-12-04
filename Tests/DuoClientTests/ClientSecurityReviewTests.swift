import Foundation
import Network
import Testing
import DuoCore
@testable import DuoWorkspace

@MainActor
struct ClientSecurityReviewTests {
    @Test func pairingFallsBackAndRemembersTheApprovedRoute() async throws {
        let server = try ReviewServer()
        defer { server.stop() }
        server.respond = { packet, channel in
            if packet.kind == .authorize {
                var result = AuthorizationResult(.approved, message: "Approved")
                result.supportsFileTransfer = true
                channel.send(.authorization, object: result)
            } else if packet.kind == .hello {
                channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: true, canControl: true, canCreateDisplay: true), message: "Connected"))
                RecoveryVideoFixture.send(to: channel)
            }
        }
        try await eventually { server.port != nil }
        let invitation = try PairingInvitation(name: "Two routes", address: "127.0.0.2", port: #require(server.port),
                                               hostPin: server.identity.publicKeyPin, alternateAddress: "127.0.0.1")
        let suite = "RouteFallback.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let credentials = try ReviewCredentials()
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        try model.pair(PairingInvitation.parse(invitation.link()))
        try await eventually { model.canSendInput }
        #expect(model.connectionAddress == "127.0.0.1")
        model.files.connect()
        try await eventually { model.files.ready }
        model.disconnect()
        let saved = try #require(HostLibrary(defaults: defaults, credentials: credentials).hosts.first)
        #expect(saved.connectionAddresses == ["127.0.0.1", "127.0.0.2"])
        #expect(credentials.hosts[saved.id]?.publicKeyPin == invitation.hostPin)
        model.connect(saved)
        #expect(model.connectionAddress == "127.0.0.1")
        try await eventually { model.canSendInput }
    }

    @Test func pairingAddressOverrideUsesNewRouteAndKeepsInvitedIdentity() async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        harness.respond = { packet, channel in
            if packet.kind == .authorize {
                channel.send(.authorization, object: AuthorizationResult(.approved, message: "Approved"))
            } else if packet.kind == .hello {
                channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: true, canControl: true, canCreateDisplay: true), message: "Connected"))
                RecoveryVideoFixture.send(to: channel)
            }
        }
        try await eventually { harness.port != nil }
        let invitation = try PairingInvitation(name: "Remote route", address: "unreachable.invalid", hostPin: harness.identity.publicKeyPin)
        let port: UInt16 = try #require(harness.port)
        let routed = try invitation.overridingAddress("127.0.0.1", port: port)
        let credentials = try ReviewCredentials()
        let suite = "AddressOverride.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        try model.preparePairing(routed, name: nil, mode: .control, replacing: nil)
        model.startPreparedPairing()
        try await eventually { model.canSendInput }
        let saved = try #require(model.library.hosts.first)
        #expect(saved.address == "127.0.0.1" && saved.port == routed.port)
        #expect(credentials.hosts[saved.id]?.publicKeyPin == invitation.hostPin)
    }

    @Test(arguments: [true, false])
    func trackpadNegotiatesBeforeSendingRelativeInput(hostSupportsTrackpad: Bool) async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        var hello: ClientHello?
        harness.respond = { packet, channel in
            if packet.kind == .authorize {
                var result = AuthorizationResult(.approved, message: "Approved")
                result.supportsTrackpadOnly = hostSupportsTrackpad ? true : nil
                channel.send(.authorization, object: result)
            } else if packet.kind == .hello {
                hello = try? JSONDecoder().decode(ClientHello.self, from: packet.payload)
            }
        }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        let profile = HostProfile(name: "Trackpad Mac", address: "127.0.0.1", port: try #require(harness.port))
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: harness.identity.publicKeyPin)
        let name = "TrackpadOnly.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile, mode: .trackpad)

        guard hostSupportsTrackpad else {
            try await eventually { if case .failed = model.state { return true }; return false }
            #expect(model.message.contains("Update Duo Workspace Host"))
            #expect(hello == nil && !model.needsPairing && !model.canSendInput)
            return
        }

        try await eventually { hello != nil }
        #expect(hello?.mode == .trackpad && hello?.isValid == true)
        #expect(!model.canSendInput && !model.hasVideo)
        let channel = try #require(harness.channels.last)
        channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: false, canControl: true,
            canCreateDisplay: false), message: "Trackpad connected", workspaceReady: true))
        try await eventually { model.canSendInput }
        #expect(!model.hasVideo && model.workspacePointerMode == .trackpad)

        model.input.move(CGPoint(x: 4, y: -2), in: .zero)
        model.input.beginDrag()
        try await eventually { harness.inputs.last?.kind == .leftDown }
        let movement = try #require(harness.inputs.first { $0.kind == .relativeMove })
        #expect(movement.x == 4 * model.settings.pointerSpeed)
        #expect(movement.y == -2 * model.settings.pointerSpeed)
        model.disconnect()
        try await eventually { harness.inputs.last?.kind == .releaseAll }
        #expect(!model.canSendInput && !model.input.isDragging)
    }

    @Test func switchingMonitorsReleasesInputUntilTheNewPictureIsReady() async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        var inventory = HostStatus(capabilities: Capabilities(canCapture: true, canControl: true, canCreateDisplay: false),
                                   message: "Connected")
        inventory.activeMonitor = 1
        inventory.monitors = [MacMonitor(id: 1, name: "Main", width: 1600, height: 900),
                              MacMonitor(id: 2, name: "External", width: 1920, height: 1080)]
        let first = inventory
        var requested: UInt32?
        harness.respond = { packet, channel in
            switch packet.kind {
            case .authorize:
                channel.send(.authorization, object: AuthorizationResult(.approved, message: "Approved"))
            case .hello:
                channel.send(.status, object: first)
                RecoveryVideoFixture.send(to: channel)
            case .selectMonitor:
                requested = try? JSONDecoder().decode(UInt32.self, from: packet.payload)
            default: break
            }
        }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        let profile = HostProfile(name: "Two monitors", address: "127.0.0.1", port: try #require(harness.port))
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: harness.identity.publicKeyPin)
        let suite = "MonitorTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile, mode: .control)
        try await eventually { model.canSendInput }
        model.input.beginDrag()
        model.selectMonitor(2)
        #expect(!model.canSendInput && !model.input.isDragging)
        try await eventually { requested == 2 && harness.inputs.last?.kind == .releaseAll }
        let channel = try #require(harness.channels.last)
        channel.send(.status, object: HostStatus(capabilities: inventory.capabilities, message: "Switching", captureRestarting: true))
        try await eventually { model.state == .waitingForFrame }
        RecoveryVideoFixture.send(to: channel)
        try await eventually { model.video.receivedFrames == 2 }
        #expect(!model.canSendInput)
        inventory.activeMonitor = 2
        inventory.captureRestarting = false
        inventory.monitorSelectionFinished = true
        channel.send(.status, object: inventory)
        try await eventually { model.canSendInput && model.activeMonitor == 2 }
        #expect(harness.packets.count(where: { $0 == .hello }) == 1)
    }

    @Test func captureRecoveryKeepsTheSessionAndPausesInputUntilVideoIsReady() async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        harness.respond = { packet, channel in
            if packet.kind == .authorize {
                channel.send(.authorization, object: AuthorizationResult(.approved, message: "Approved", supportsAdaptiveDisplay: true))
            } else if packet.kind == .hello {
                channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: true, canControl: true, canCreateDisplay: true), message: "Connected"))
                RecoveryVideoFixture.send(to: channel)
            }
        }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        let profile = HostProfile(name: "Capture recovery", address: "127.0.0.1", port: try #require(harness.port))
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: harness.identity.publicKeyPin)
        let name = "CaptureRecovery.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var uptime: TimeInterval = 100
        let model = SessionModel(defaults: defaults, credentials: credentials, uptime: { uptime })
        defer { model.disconnect() }
        model.connect(profile, mode: .extend)
        model.display.reportViewport(CGSize(width: 951, height: 635))
        try await eventually {
            if model.canSendInput { return true }
            if case .failed = model.state { return true }
            return false
        }
        try #require(model.canSendInput)
        uptime = 108
        try await eventually { model.roundTripMilliseconds != nil }

        let channel = try #require(harness.channels.last)
        model.input.modifier(.shift)
        model.input.composition = "にほん"
        try await eventually { harness.inputs.last?.kind == .keyDown }
        let capabilities = Capabilities(canCapture: true, canControl: true, canCreateDisplay: true)
        channel.send(.status, object: HostStatus(capabilities: capabilities, message: "Restoring screen capture…", captureRestarting: true))
        try await eventually { model.state == .waitingForFrame }
        #expect(model.hasVideo && model.canControl && !model.canSendInput)
        #expect(model.input.modifiers.isEmpty && model.active?.id == profile.id)
        #expect(model.input.composition == "にほん")
        try await eventually { harness.inputs.last?.kind == .releaseAll }
        let before = harness.inputs.count
        model.input.type("must not send while capture is unavailable")
        model.display.reportViewport(CGSize(width: 669, height: 917))
        RecoveryVideoFixture.send(to: channel)
        try await eventually { model.video.receivedFrames == 2 }
        let pingsBeforeDeadline = harness.packets.count(where: { $0 == .ping })
        uptime = 115
        try await eventually { harness.packets.count(where: { $0 == .ping }) > pingsBeforeDeadline }
        #expect(model.state == .waitingForFrame && !model.canSendInput)
        #expect(harness.inputs.count == before)
        #expect(!harness.packets.contains(.resizeDesktop))
        channel.send(.status, object: HostStatus(capabilities: capabilities, message: "Connected", captureRestarting: false))
        try await eventually { model.canSendInput && harness.packets.contains(.resizeDesktop) }
        #expect(model.reconnectAttempt == 0 && !model.needsPairing)
        #expect(harness.packets.count(where: { $0 == .hello }) == 1)
        #expect(credentials.hosts[profile.id]?.publicKeyPin == harness.identity.publicKeyPin)
        let reset = model.input.keyboardResetID
        model.input.composition = "must cancel if control permission is lost"
        channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: true, canControl: false, canCreateDisplay: true), message: "Restoring screen capture…", captureRestarting: true))
        try await eventually { model.state == .waitingForFrame }
        #expect(model.input.composition.isEmpty && model.input.keyboardResetID > reset)
        #expect(!model.canControl && !model.canSendInput)
        channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: false, canControl: false, canCreateDisplay: true), message: "Permission required"))
        try await eventually { if case .failed = model.state { return true }; return false }
        #expect(!model.canSendInput && !model.hasVideo && !model.needsPairing)
        #expect(model.reconnectAttempt == 0)
        #expect(credentials.hosts[profile.id]?.publicKeyPin == harness.identity.publicKeyPin)
    }

    @Test func handshakeConnectionLossRetriesWithoutRequestingNewPairing() async throws {
        let harness = try HandshakeDropServer()
        defer { harness.stop() }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        let pin = try LocalIdentity().publicKeyPin
        let profile = HostProfile(name: "Interrupted TLS", address: "127.0.0.1", port: try #require(harness.port))
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: pin)
        let name = "DuoSecurityTest.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile)
        try await eventually {
            if model.state == .reconnecting { return true }
            if case .failed = model.state { return true }
            return false
        }
        #expect(!model.needsPairing)
        try #require(model.state == .reconnecting)
        #expect(model.reconnectAttempt == 1)
        #expect(credentials.hosts[profile.id]?.publicKeyPin == pin)
        #expect(!model.canControl && !model.hasVideo)
        try await eventually { harness.connectionCount >= 2 }
        #expect(!model.needsPairing)
        #expect(credentials.hosts[profile.id]?.publicKeyPin == pin)
    }

    @Test func disablingReconnectCancelsThePendingRetry() async throws {
        let harness = try ReviewServer()
        try await eventually { harness.port != nil }
        let port = try #require(harness.port)
        harness.stop()
        let credentials = try ReviewCredentials()
        let profile = HostProfile(name: "Retry test", address: "127.0.0.1", port: port)
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: harness.identity.publicKeyPin)
        let name = "DuoSecurityTest.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile)
        try await eventually { model.state == .reconnecting }
        model.settings.automaticReconnect = false
        try await eventually { if case .failed = model.state { return true }; return false }
        #expect(model.reconnectAttempt == 1)
        #expect(!model.hasVideo)
    }
    @Test func wrongPinnedIdentityFailsWithoutAutomaticRetry() async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        var profile = HostProfile(name: "Wrong pin test", address: "127.0.0.1", port: try #require(harness.port))
        profile.alternateAddress = "localhost"
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: try LocalIdentity().publicKeyPin)
        let name = "DuoSecurityTest.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile)
        try await eventually { if case .failed = model.state { return true }; return false }
        #expect(model.needsPairing)
        #expect(model.reconnectAttempt == 0)
        #expect(!model.canControl && !model.hasVideo)
        #expect(harness.packets.isEmpty)
        #expect(harness.channels.count == 1)
    }

    @Test(arguments: [false, true]) func statusBeforeApprovalCannotEnableControls(captureRestarting: Bool) async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        harness.respond = { packet, channel in
            if packet.kind == .authorize {
                channel.send(.status, object: HostStatus(capabilities: Capabilities(canCapture: true, canControl: true, canCreateDisplay: true), message: "Unapproved", captureRestarting: captureRestarting ? true : nil))
            }
        }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials()
        let profile = HostProfile(name: "Unapproved test", address: "127.0.0.1", port: try #require(harness.port))
        credentials.hosts[profile.id] = HostCredential(publicKeyPin: harness.identity.publicKeyPin)
        let name = "DuoSecurityTest.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        model.connect(profile)
        try await eventually { if case .failed = model.state { return true }; return false }
        #expect(!model.canControl && !model.hasVideo)
        #expect(!harness.packets.contains(.hello))
    }

    @Test func failedCredentialSaveDoesNotStartCaptureAndCanBeRetried() async throws {
        let harness = try ReviewServer()
        defer { harness.stop() }
        harness.respond = { packet, channel in
            if packet.kind == .authorize { channel.send(.authorization, object: AuthorizationResult(.approved, message: "Approved")) }
        }
        try await eventually { harness.port != nil }
        let credentials = try ReviewCredentials(); credentials.rejectSave = true
        let invitation = try PairingInvitation(name: "Persistence test", address: "127.0.0.1", port: #require(harness.port), hostPin: harness.identity.publicKeyPin)
        let name = "DuoSecurityTest.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = SessionModel(defaults: defaults, credentials: credentials)
        defer { model.disconnect() }
        try model.pair(invitation)
        try await eventually { if case .failed = model.state { return true }; return false }
        #expect(model.library.hosts.isEmpty)
        #expect(model.message.contains("Keychain"))
        #expect(!harness.packets.contains(.hello))
        #expect(!model.hasVideo && !model.canControl)
        credentials.rejectSave = false
        model.reconnect()
        try await eventually { harness.packets.contains(.hello) }
        #expect(model.library.hosts.count == 1)
        #expect(credentials.hosts.count == 1)
    }

    private func eventually(_ condition: () -> Bool) async throws {
        for _ in 0..<200 { if condition() { return }; try await Task.sleep(for: .milliseconds(30)) }
        throw ReviewTimeout()
    }
    private struct ReviewTimeout: Error {}
}

@MainActor private final class ReviewCredentials: ClientCredentials {
    let localIdentity: LocalIdentity
    var hosts: [UUID: HostCredential] = [:]
    var rejectSave = false
    init() throws { localIdentity = try LocalIdentity() }
    func identity() throws -> LocalIdentity { localIdentity }
    func host(_ id: UUID) throws -> HostCredential? { hosts[id] }
    func save(_ credential: HostCredential, for id: UUID) throws {
        if rejectSave { throw IdentityError.keychain(-1) }
        hosts[id] = credential
    }
    func remove(_ id: UUID) throws { hosts.removeValue(forKey: id) }
}

@MainActor private final class ReviewServer {
    let identity: LocalIdentity
    let listener: NWListener
    var port: UInt16?
    var packets: [MessageKind] = []
    var inputs: [InputEvent] = []
    var channels: [SecureChannel] = []
    var respond: ((Packet, SecureChannel) -> Void)?

    init() throws {
        identity = try LocalIdentity()
        listener = try NWListener(using: SecureParameters.server(identity: identity, loopbackOnly: true), on: .any)
        listener.stateUpdateHandler = { [weak self] state in Task { @MainActor in
            if case .ready = state { self?.port = self?.listener.port?.rawValue }
        } }
        listener.newConnectionHandler = { [weak self] connection in Task { @MainActor in
            guard let self else { return }
            let channel = SecureChannel(connection)
            self.channels.append(channel)
            channel.onPacket = { [weak self, weak channel] packet in Task { @MainActor in
                guard let self, let channel else { return }
                self.packets.append(packet.kind)
                if packet.kind == .input, let event = try? JSONDecoder().decode(InputEvent.self, from: packet.payload) {
                    self.inputs.append(event)
                }
                if packet.kind == .ping { channel.send(.pong, payload: packet.payload) }
                else { self.respond?(packet, channel) }
            } }
            channel.start()
        } }
        listener.start(queue: DispatchQueue(label: "DuoSecurityReview.Server"))
    }
    func stop() { channels.forEach { $0.cancel() }; listener.cancel() }
}
