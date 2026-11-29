import CoreGraphics
import Testing
@testable import DuoHost

@MainActor
struct KeyboardDeliveryTests {
    @Test func activationBatchPreservesKeyOrder() async throws {
        let queue = KeyboardDeliveryQueue()
        var activations = 0
        var delivered: [Int64] = []
        for code in [UInt16(1), 2, 3] {
            let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true))
            queue.enqueue(event, activate: { activations += 1 }) { events in
                delivered += events.map { $0.getIntegerValueField(.keyboardEventKeycode) }
            }
        }
        #expect(delivered.isEmpty)
        try await queue.waitForDelivery()
        #expect(activations == 1)
        #expect(delivered == [1, 2, 3])
    }

    @Test func disconnectDiscardsPendingKeysBeforeNextTargetActivates() async throws {
        let queue = KeyboardDeliveryQueue()
        let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: 1, keyDown: true))
        var oldTargetDeliveries = 0
        var newTargetDeliveries = 0
        queue.enqueue(event, activate: {}) { oldTargetDeliveries += $0.count }
        queue.cancel()
        queue.enqueue(event, activate: {}) { newTargetDeliveries += $0.count }
        try await queue.waitForDelivery()
        #expect(oldTargetDeliveries == 0)
        #expect(newTargetDeliveries == 1)
    }

    @Test func canceledReplayDoesNotContinueAfterDelivery() async throws {
        let queue = KeyboardDeliveryQueue()
        let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: 1, keyDown: true))
        queue.enqueue(event, activate: {}) { _ in }
        let replay = Task { try await queue.waitForDelivery() }
        replay.cancel()
        do {
            try await replay.value
            Issue.record("Canceled replay continued")
        } catch is CancellationError {
        }
        queue.cancel()
    }
}
