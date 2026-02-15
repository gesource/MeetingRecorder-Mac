import Foundation
import CoreMedia
import CoreVideo
@testable import MeetingRecorder

actor MockVideoWriterService: VideoWriterServiceProtocol {
    var isCreated = false
    var isFinalized = false
    var isPaused = false
    var videoFrameCount = 0
    var audioSampleCount = 0

    func createFile(at url: URL, width: Int, height: Int, frameRate: Int, bitrate: Int) throws {
        isCreated = true
        isFinalized = false
    }

    func writeVideoFrame(_ pixelBuffer: CVPixelBuffer, presentationTime: CMTime) {
        videoFrameCount += 1
    }

    func writeAudioSamples(_ samples: [Float]) {
        audioSampleCount += 1
    }

    func pause() {
        isPaused = true
    }

    func resume() {
        isPaused = false
    }

    func finalize() throws {
        isFinalized = true
        isCreated = false
    }
}
