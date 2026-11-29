import CoreGraphics

@MainActor
final class KeyboardDeliveryQueue {
    private var events: [CGEvent] = []
    private var delivery: Task<Void, Never>?

    var isPending: Bool { delivery != nil }

    func enqueue(_ event: CGEvent, activate: () -> Void,
                 deliver: @escaping @MainActor ([CGEvent]) -> Void) {
        events.append(event)
        guard delivery == nil else { return }
        activate()
        delivery = Task { [weak self] in
            // App activation needs to settle before posting to its process.
            do { try await Task.sleep(for: .milliseconds(120)) } catch { return }
            guard !Task.isCancelled, let self else { return }
            let pending = self.events
            self.events.removeAll()
            self.delivery = nil
            deliver(pending)
        }
    }

    func waitForDelivery() async throws {
        try Task.checkCancellation()
        await delivery?.value
        try Task.checkCancellation()
    }

    func cancel() {
        delivery?.cancel()
        delivery = nil
        events.removeAll()
    }
}
