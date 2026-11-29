import SwiftUI

struct SessionFrameCount: View {
    let video: SessionVideo

    var body: some View {
        LabeledContent("Frames received") { Text(video.receivedFrames, format: .number).monospacedDigit() }
    }
}
