import Testing
import Foundation
@testable import MeetingRecorder

struct AudioUtilitiesTests {

    @Test func floatToInt16Conversion() {
        let samples: [Float] = [0.0, 1.0, -1.0, 0.5, -0.5]
        let data = AudioUtilities.floatToInt16Data(samples)
        #expect(data.count == samples.count * MemoryLayout<Int16>.size)

        let int16Values = data.withUnsafeBytes { ptr in
            Array(ptr.bindMemory(to: Int16.self))
        }

        // 0.0 -> 0
        #expect(int16Values[0] == 0)
        // 1.0 -> Int16.max (32767)
        #expect(int16Values[1] == Int16.max)
        // -1.0 * 32767 = -32767 (scale is Int16.max, not abs(Int16.min))
        #expect(int16Values[2] == -Int16.max)
    }

    @Test func floatToInt24Conversion() {
        let samples: [Float] = [0.0, 1.0, -1.0]
        let data = AudioUtilities.floatToInt24Data(samples)
        #expect(data.count == samples.count * 3)

        // Check that 0.0 produces three zero bytes
        #expect(data[0] == 0)
        #expect(data[1] == 0)
        #expect(data[2] == 0)
    }

    @Test func levelCalculationSilence() {
        let samples = [Float](repeating: 0, count: 1024)
        let level = samples.withUnsafeBufferPointer { buffer in
            AudioUtilities.calculateLevel(from: buffer)
        }
        #expect(level.averagePower == -160)
        #expect(level.peakPower == -160)
        #expect(!level.isClipping)
    }

    @Test func levelCalculationFullScale() {
        let samples = [Float](repeating: 1.0, count: 1024)
        let level = samples.withUnsafeBufferPointer { buffer in
            AudioUtilities.calculateLevel(from: buffer)
        }
        #expect(level.averagePower > -1.0) // Should be close to 0 dB
        #expect(level.peakPower > -1.0)
        #expect(level.isClipping) // Peak > -0.5 dBFS
    }

    @Test func gainApplication() {
        var samples: [Float] = [0.5, -0.5, 1.0, -1.0]
        samples.withUnsafeMutableBufferPointer { buffer in
            AudioUtilities.applyGain(buffer, gain: 0.5)
        }
        #expect(abs(samples[0] - 0.25) < 0.001)
        #expect(abs(samples[1] - (-0.25)) < 0.001)
    }

    @Test func clampValues() {
        var samples: [Float] = [2.0, -2.0, 0.5, -0.5]
        samples.withUnsafeMutableBufferPointer { buffer in
            AudioUtilities.clamp(buffer)
        }
        #expect(samples[0] == 1.0)
        #expect(samples[1] == -1.0)
        #expect(samples[2] == 0.5)
        #expect(samples[3] == -0.5)
    }

    // MARK: - planarToInterleaved Tests

    @Test func planarToInterleavedStereo() {
        // [L0,L1,L2,L3, R0,R1,R2,R3] → [L0,R0, L1,R1, L2,R2, L3,R3]
        let planar: [Float] = [1, 2, 3, 4, 5, 6, 7, 8]
        let result = AudioUtilities.planarToInterleaved(planar, channelCount: 2)
        #expect(result == [1, 5, 2, 6, 3, 7, 4, 8])
    }

    @Test func planarToInterleavedMono() {
        // モノラルの場合は変換不要でそのまま返る
        let mono: [Float] = [1, 2, 3, 4]
        let result = AudioUtilities.planarToInterleaved(mono, channelCount: 1)
        #expect(result == [1, 2, 3, 4])
    }

    @Test func planarToInterleavedLargeBuffer() {
        // 1024フレーム × 2ch の変換精度検証
        let framesPerChannel = 1024
        let channelCount = 2
        var planar = [Float](repeating: 0, count: framesPerChannel * channelCount)

        // L channel: 0, 1, 2, ... 1023
        // R channel: 1024, 1025, ... 2047
        for i in 0..<framesPerChannel {
            planar[i] = Float(i)                           // L
            planar[framesPerChannel + i] = Float(framesPerChannel + i)  // R
        }

        let result = AudioUtilities.planarToInterleaved(planar, channelCount: channelCount)
        #expect(result.count == framesPerChannel * channelCount)

        // 全フレームのインターリーブ配置を検証
        for i in 0..<framesPerChannel {
            #expect(result[i * 2] == Float(i), "Frame \(i) L mismatch")
            #expect(result[i * 2 + 1] == Float(framesPerChannel + i), "Frame \(i) R mismatch")
        }
    }

    // MARK: - monoToStereo Tests

    @Test func monoToStereoConversion() {
        // [1,2,3,4] → [1,1, 2,2, 3,3, 4,4]
        let mono: [Float] = [1, 2, 3, 4]
        let result = AudioUtilities.monoToStereo(mono)
        #expect(result == [1, 1, 2, 2, 3, 3, 4, 4])
    }

    @Test func monoToStereoEmpty() {
        let result = AudioUtilities.monoToStereo([])
        #expect(result.isEmpty)
    }

    @Test func monoToStereoSingleSample() {
        let result = AudioUtilities.monoToStereo([0.5])
        #expect(result == [0.5, 0.5])
    }

    @Test func audioLevelInfoNormalization() {
        let level = AudioLevelInfo(averagePower: -30, peakPower: -10)
        #expect(level.normalizedAverage == 0.5) // (-30 - (-60)) / (0 - (-60)) = 30/60
        #expect(!level.isClipping)

        let clipping = AudioLevelInfo(averagePower: -1, peakPower: 0)
        #expect(clipping.isClipping)
    }
}
