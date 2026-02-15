import Foundation

/// 音声レベル情報を保持する構造体
///
/// dB単位で平均パワーとピークパワーを表現し、クリッピング検出や
/// UIでの表示用に正規化された値を提供します。
struct AudioLevelInfo: Sendable {
    /// 平均パワー（dB）
    let averagePower: Float
    /// ピークパワー（dB）
    let peakPower: Float

    /// クリッピング（音割れ）が発生しているかどうか
    var isClipping: Bool {
        peakPower > -0.5
    }

    /// 無音を表す定数値
    static let silence = AudioLevelInfo(averagePower: -160, peakPower: -160)

    /// 正規化された平均パワー（0.0〜1.0の範囲）
    var normalizedAverage: Float {
        let minDB: Float = -60
        let clamped = max(minDB, min(0, averagePower))
        return (clamped - minDB) / (0 - minDB)
    }

    /// 正規化されたピークパワー（0.0〜1.0の範囲）
    var normalizedPeak: Float {
        let minDB: Float = -60
        let clamped = max(minDB, min(0, peakPower))
        return (clamped - minDB) / (0 - minDB)
    }
}
