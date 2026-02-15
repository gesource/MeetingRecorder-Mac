import Foundation

/// 録音・録画処理で発生する可能性のあるエラー
enum RecordingError: LocalizedError {
    case microphoneUnavailable
    case systemAudioUnavailable
    case permissionDenied(PermissionType)
    case diskSpaceInsufficient(availableMB: Int64)
    case audioSyncFailed
    case fileWriteFailed(Error)
    case deviceDisconnected
    case screenCaptureSetupFailed(String)
    case invalidAudioFormat

    var errorDescription: String? {
        switch self {
        case .microphoneUnavailable:
            return "マイクが利用できません"
        case .systemAudioUnavailable:
            return "システムオーディオが利用できません"
        case .permissionDenied(let type):
            return "\(type.displayName)の権限が拒否されました"
        case .diskSpaceInsufficient(let availableMB):
            return "ディスク容量が不足しています（残り\(availableMB)MB）"
        case .audioSyncFailed:
            return "音声の同期に失敗しました"
        case .fileWriteFailed(let error):
            return "ファイルの書き込みに失敗しました: \(error.localizedDescription)"
        case .deviceDisconnected:
            return "音声デバイスが切断されました"
        case .screenCaptureSetupFailed(let reason):
            return "画面キャプチャの設定に失敗しました: \(reason)"
        case .invalidAudioFormat:
            return "無効な音声フォーマットです"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .microphoneUnavailable:
            return "マイクが接続されているか確認してください"
        case .systemAudioUnavailable:
            return "システム環境設定でオーディオ出力を確認してください"
        case .permissionDenied(let type):
            return "システム設定 > プライバシーとセキュリティで\(type.displayName)を許可してください"
        case .diskSpaceInsufficient:
            return "不要なファイルを削除してディスク容量を確保してください（最低1GB必要）"
        case .audioSyncFailed:
            return "録音を再開してください"
        case .fileWriteFailed:
            return "保存先フォルダの権限を確認してください"
        case .deviceDisconnected:
            return "デバイスを再接続してください"
        case .screenCaptureSetupFailed:
            return "アプリを再起動してください"
        case .invalidAudioFormat:
            return "設定を確認してください"
        }
    }
}

/// システム権限の種類を表す列挙型
enum PermissionType: Sendable {
    case microphone
    case screenCapture

    var displayName: String {
        switch self {
        case .microphone:
            return "マイク"
        case .screenCapture:
            return "画面収録"
        }
    }
}
