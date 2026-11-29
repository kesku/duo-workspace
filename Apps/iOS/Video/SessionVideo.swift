import Foundation
import Observation
import DuoCore

@MainActor @Observable
final class SessionVideo {
    private(set) var frameAspect = 1.6
    private(set) var receivedFrames = 0
    private(set) var width = 0
    private(set) var height = 0
    @ObservationIgnored let renderer = VideoRenderer()
    @ObservationIgnored private let factory = VideoSampleFactory()

    func beginConnection() { receivedFrames = 0 }

    func configure(_ configuration: VideoConfiguration) throws {
        try factory.configure(configuration)
        renderer.clear()
        frameAspect = Double(configuration.width) / Double(configuration.height)
        width = configuration.width
        height = configuration.height
    }

    func enqueue(_ data: Data) throws {
        renderer.enqueue(try factory.sample(data))
        receivedFrames += 1
    }

    func disconnect() {
        width = 0
        height = 0
        renderer.clear()
        factory.reset()
    }
}
