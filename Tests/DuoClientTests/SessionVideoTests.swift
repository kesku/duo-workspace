import Foundation
import Testing
@testable import DuoWorkspace

@MainActor
struct SessionVideoTests {
    @Test func connectionResetDropsDecoderButRetainsLastSessionStatisticsUntilReconnect() throws {
        let video = SessionVideo()
        video.beginConnection()
        try video.configure(RecoveryVideoFixture.configuration)
        try video.enqueue(RecoveryVideoFixture.frame)
        #expect(video.width == 320 && video.height == 240)
        #expect(video.frameAspect == 320.0 / 240.0)
        #expect(video.receivedFrames == 1)

        video.disconnect()
        #expect(video.width == 0 && video.height == 0)
        #expect(video.receivedFrames == 1)
        #expect(video.frameAspect == 320.0 / 240.0)
        #expect(throws: (any Error).self) { try video.enqueue(RecoveryVideoFixture.frame) }
        #expect(video.receivedFrames == 1)

        video.beginConnection()
        #expect(video.receivedFrames == 0)
        try video.configure(RecoveryVideoFixture.configuration)
        try video.enqueue(RecoveryVideoFixture.frame)
        #expect(video.receivedFrames == 1)
    }
}
