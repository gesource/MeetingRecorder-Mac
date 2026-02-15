import Foundation
import CoreMedia

protocol AudioCaptureServiceProtocol: Sendable {
    var volume: Float { get }
    var isMuted: Bool { get }
    var audioLevel: AudioLevelInfo { get }

    func processSampleBuffer(_ sampleBuffer: CMSampleBuffer) -> [Float]?
}
