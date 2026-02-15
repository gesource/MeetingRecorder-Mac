import Foundation
import CoreMedia
import Accelerate

@Observable
final class SystemAudioService: @unchecked Sendable {
    var volume: Float = 1.0
    var isMuted: Bool = false
    var audioLevel: AudioLevelInfo = .silence

    func processSampleBuffer(_ sampleBuffer: CMSampleBuffer) -> [Float]? {
        guard var samples = AudioUtilities.extractInterleavedSamples(from: sampleBuffer) else {
            return nil
        }

        // Calculate level before applying gain/mute
        samples.withUnsafeBufferPointer { buffer in
            self.audioLevel = AudioUtilities.calculateLevel(from: buffer)
        }

        if isMuted {
            return [Float](repeating: 0, count: samples.count)
        }

        if volume != 1.0 {
            samples.withUnsafeMutableBufferPointer { buffer in
                AudioUtilities.applyGain(buffer, gain: volume)
            }
        }

        return samples
    }
}
