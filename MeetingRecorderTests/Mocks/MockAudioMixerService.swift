import Foundation
@testable import MeetingRecorder

actor MockAudioMixerService: AudioMixerServiceProtocol {
    var receivedMicSamples: [[Float]] = []
    var receivedSysSamples: [[Float]] = []
    var isStarted = false
    var isStopped = false
    var isPaused = false

    func receiveMicrophoneAudio(_ samples: [Float]) {
        receivedMicSamples.append(samples)
    }

    func receiveSystemAudio(_ samples: [Float]) {
        receivedSysSamples.append(samples)
    }

    func start(fileWriter: any FileWriterServiceProtocol, bitDepth: BitDepth, microphoneEnabled: Bool, videoWriter: (any VideoWriterServiceProtocol)?) {
        isStarted = true
        isStopped = false
    }

    func stop() {
        isStopped = true
        isStarted = false
        isPaused = false
    }

    func pause() {
        isPaused = true
    }

    func resume() {
        isPaused = false
    }
}
