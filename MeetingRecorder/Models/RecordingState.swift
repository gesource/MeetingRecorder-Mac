import Foundation

/// 録音・録画の状態を表す列挙型
enum RecordingState: Sendable {
    /// 待機中（録音していない状態）
    case idle
    /// カウントダウン中
    case countingDown
    /// 録音中
    case recording
    /// 一時停止中
    case paused

    /// UI表示用のテキスト
    var displayText: String {
        switch self {
        case .idle:
            return "待機中"
        case .countingDown:
            return "カウントダウン中"
        case .recording:
            return "録音中"
        case .paused:
            return "一時停止"
        }
    }

    /// 録音セッションがアクティブかどうか（録音中または一時停止中）
    var isActive: Bool {
        switch self {
        case .recording, .paused:
            return true
        case .idle, .countingDown:
            return false
        }
    }
}
