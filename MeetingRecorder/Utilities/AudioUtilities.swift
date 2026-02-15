import Foundation
import Accelerate
import CoreMedia
import OSLog

/// 音声処理のユーティリティ関数を提供する列挙型
///
/// Accelerateフレームワークを使用した高速な音声レベル計算、ゲイン適用、
/// フォーマット変換などの機能を提供します。
enum AudioUtilities {

    /// Float配列から音声レベルを計算する
    /// - Parameters:
    ///   - samples: Float形式の音声サンプル
    ///   - channelCount: チャンネル数
    /// - Returns: 平均パワーとピークパワーを含む音声レベル情報
    static func calculateLevel(from samples: UnsafeBufferPointer<Float>, channelCount: Int = 1) -> AudioLevelInfo {
        guard !samples.isEmpty else { return .silence }

        var rms: Float = 0
        var peak: Float = 0
        let count = vDSP_Length(samples.count)

        vDSP_rmsqv(samples.baseAddress!, 1, &rms, count)
        vDSP_maxmgv(samples.baseAddress!, 1, &peak, count)

        let rmsDB = rms > 0 ? 20 * log10(rms) : -160
        let peakDB = peak > 0 ? 20 * log10(peak) : -160

        return AudioLevelInfo(averagePower: rmsDB, peakPower: peakDB)
    }

    /// 音声サンプルにゲインを適用する
    /// - Parameters:
    ///   - samples: ゲインを適用する音声サンプル
    ///   - gain: 適用するゲイン値（1.0が等倍）
    static func applyGain(_ samples: UnsafeMutableBufferPointer<Float>, gain: Float) {
        guard !samples.isEmpty else { return }
        var g = gain
        vDSP_vsmul(samples.baseAddress!, 1, &g, samples.baseAddress!, 1, vDSP_Length(samples.count))
    }

    /// 音声サンプルを-1.0〜1.0の範囲にクランプする
    /// - Parameter samples: クランプする音声サンプル
    static func clamp(_ samples: UnsafeMutableBufferPointer<Float>) {
        guard !samples.isEmpty else { return }
        var low: Float = -1.0
        var high: Float = 1.0
        vDSP_vclip(samples.baseAddress!, 1, &low, &high, samples.baseAddress!, 1, vDSP_Length(samples.count))
    }

    // MARK: - Planar to Interleaved Conversion

    /// CMSampleBufferからFloat配列を取得し、非インターリーブの場合はインターリーブに変換する
    ///
    /// 非インターリーブ（プラナー）形式の音声を、ミキサーが期待するインターリーブ形式に変換します。
    /// モノラル入力は自動的にステレオに変換されます。
    /// - Parameter sampleBuffer: 音声データを含むCMSampleBuffer
    /// - Returns: インターリーブ形式のFloat配列（変換失敗時はnil）
    static func extractInterleavedSamples(from sampleBuffer: CMSampleBuffer) -> [Float]? {
        guard let blockBuffer = sampleBuffer.dataBuffer else { return nil }

        var length = 0
        var dataPointer: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(
            blockBuffer, atOffset: 0, lengthAtOffsetOut: nil,
            totalLengthOut: &length, dataPointerOut: &dataPointer
        )
        guard status == kCMBlockBufferNoErr, let dataPointer else { return nil }

        let floatCount = length / MemoryLayout<Float>.size
        guard floatCount > 0 else { return nil }

        let floatPointer = UnsafeRawPointer(dataPointer).bindMemory(to: Float.self, capacity: floatCount)
        let samples = Array(UnsafeBufferPointer(start: floatPointer, count: floatCount))

        // フォーマット確認: 非インターリーブかどうか
        guard let formatDesc = sampleBuffer.formatDescription,
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee else {
            AppLogger.audio.debug("ASBD取得失敗 — そのまま返却")
            return samples
        }

        let channelCount = Int(asbd.mChannelsPerFrame)
        let isNonInterleaved = (asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0

        AppLogger.audio.debug(
            "ASBD: ch=\(channelCount) rate=\(asbd.mSampleRate) flags=\(asbd.mFormatFlags) nonInterleaved=\(isNonInterleaved)"
        )

        var result = samples

        if isNonInterleaved && channelCount > 1 {
            result = planarToInterleaved(samples, channelCount: channelCount)
        }

        // モノラル入力をステレオに変換（Mixerは常にステレオインターリーブを前提）
        if channelCount == 1 {
            result = monoToStereo(result)
        }

        return result
    }

    /// 非インターリーブ（planar）配列をインターリーブ配列に変換する
    ///
    /// [L0,L1,...,Ln, R0,R1,...,Rn] → [L0,R0, L1,R1, ..., Ln,Rn]
    /// - Parameters:
    ///   - samples: 非インターリーブ形式の音声サンプル
    ///   - channelCount: チャンネル数
    /// - Returns: インターリーブ形式の音声サンプル
    static func planarToInterleaved(_ samples: [Float], channelCount: Int) -> [Float] {
        guard channelCount > 1 else { return samples }

        let totalSamples = samples.count
        let framesPerChannel = totalSamples / channelCount
        guard framesPerChannel > 0 else { return samples }

        // framesPerChannel * channelCount分だけ使用（端数は切り捨て）
        let usedSamples = framesPerChannel * channelCount
        var interleaved = [Float](repeating: 0, count: usedSamples)

        samples.withUnsafeBufferPointer { src in
            interleaved.withUnsafeMutableBufferPointer { dst in
                for ch in 0..<channelCount {
                    // cblas_scopy: src[ch*framesPerChannel + i] → dst[i*channelCount + ch]
                    cblas_scopy(
                        Int32(framesPerChannel),
                        src.baseAddress! + ch * framesPerChannel, 1,
                        dst.baseAddress! + ch, Int32(channelCount)
                    )
                }
            }
        }

        return interleaved
    }

    /// モノラル配列をステレオインターリーブに変換する（両チャンネルに複製）
    ///
    /// [M0,M1,...,Mn] → [M0,M0, M1,M1, ..., Mn,Mn]
    /// - Parameter mono: モノラルの音声サンプル
    /// - Returns: ステレオインターリーブ形式の音声サンプル
    static func monoToStereo(_ mono: [Float]) -> [Float] {
        let frameCount = mono.count
        var stereo = [Float](repeating: 0, count: frameCount * 2)
        mono.withUnsafeBufferPointer { src in
            stereo.withUnsafeMutableBufferPointer { dst in
                cblas_scopy(Int32(frameCount), src.baseAddress!, 1, dst.baseAddress!, 2)
                cblas_scopy(Int32(frameCount), src.baseAddress!, 1, dst.baseAddress! + 1, 2)
            }
        }
        return stereo
    }

    // MARK: - Bit Depth Conversion

    /// Float配列を16ビットPCMデータに変換する
    /// - Parameter samples: Float形式の音声サンプル（-1.0〜1.0）
    /// - Returns: 16ビットリトルエンディアンのPCMデータ
    static func floatToInt16Data(_ samples: [Float]) -> Data {
        let count = samples.count
        var scaled = [Float](repeating: 0, count: count)
        var scale = Float(Int16.max)
        vDSP_vsmul(samples, 1, &scale, &scaled, 1, vDSP_Length(count))

        var low = Float(Int16.min)
        var high = Float(Int16.max)
        var clipped = [Float](repeating: 0, count: count)
        vDSP_vclip(&scaled, 1, &low, &high, &clipped, 1, vDSP_Length(count))

        var int16Samples = [Int16](repeating: 0, count: count)
        vDSP_vfix16(&clipped, 1, &int16Samples, 1, vDSP_Length(count))

        return int16Samples.withUnsafeBufferPointer { buffer in
            Data(bytes: buffer.baseAddress!, count: count * MemoryLayout<Int16>.size)
        }
    }

    /// Float配列を24ビットPCMデータに変換する
    /// - Parameter samples: Float形式の音声サンプル（-1.0〜1.0）
    /// - Returns: 24ビットリトルエンディアンのPCMデータ
    static func floatToInt24Data(_ samples: [Float]) -> Data {
        let count = samples.count
        var data = Data(capacity: count * 3)
        let scale = Float(1 << 23 - 1) // 8388607

        for sample in samples {
            let clamped = max(-1.0, min(1.0, sample))
            var intVal = Int32(clamped * scale)
            intVal = max(-8388608, min(8388607, intVal))

            // Little-endian: write 3 bytes
            data.append(UInt8(intVal & 0xFF))
            data.append(UInt8((intVal >> 8) & 0xFF))
            data.append(UInt8((intVal >> 16) & 0xFF))
        }

        return data
    }
}
