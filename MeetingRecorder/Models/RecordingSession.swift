import Foundation

/// 音声のビット深度を表す列挙型
enum BitDepth: Int, CaseIterable, Sendable {
    /// 16ビット
    case sixteen = 16
    /// 24ビット
    case twentyFour = 24

    /// サンプルあたりのバイト数
    var bytesPerSample: Int {
        rawValue / 8
    }

    /// UI表示用の名前
    var displayName: String {
        "\(rawValue)bit"
    }
}

/// 録音・録画セッションの情報を管理する構造体
///
/// 録音の開始時刻、ファイルURL、音声設定、一時停止時間などを保持し、
/// 録音時間の計算やフォーマット変換を行います。
struct RecordingSession: Sendable {
    /// 録音開始時刻
    let startTime: Date
    /// 音声ファイルの保存先URL
    let fileURL: URL
    /// 映像ファイルの保存先URL（映像録画が有効な場合のみ）
    let videoFileURL: URL?
    /// サンプリングレート（Hz）
    let sampleRate: Int
    /// チャンネル数（ステレオの場合は2）
    let channelCount: Int
    /// ビット深度
    let bitDepth: BitDepth

    /// 一時停止していた累計時間
    private(set) var pausedDuration: TimeInterval = 0
    /// 最後に一時停止した時刻
    private(set) var lastPausedAt: Date?

    /// 実際の録音時間（一時停止時間を除く）
    var duration: TimeInterval {
        let total = Date().timeIntervalSince(startTime)
        let currentPause: TimeInterval
        if let pauseStart = lastPausedAt {
            currentPause = Date().timeIntervalSince(pauseStart)
        } else {
            currentPause = 0
        }
        return total - pausedDuration - currentPause
    }

    /// フォーマットされた録音時間（HH:MM:SS形式）
    var formattedDuration: String {
        RecordingSession.formatDuration(duration)
    }

    /// 録音を一時停止する
    mutating func pause() {
        lastPausedAt = Date()
    }

    /// 録音を再開する
    mutating func resume() {
        if let pauseStart = lastPausedAt {
            pausedDuration += Date().timeIntervalSince(pauseStart)
            lastPausedAt = nil
        }
    }

    /// 時間間隔をHH:MM:SS形式の文字列に変換する
    /// - Parameter interval: 変換する時間間隔（秒）
    /// - Returns: フォーマットされた時間文字列
    static func formatDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = Int(max(0, interval))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
