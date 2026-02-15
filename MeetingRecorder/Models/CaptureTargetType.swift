import Foundation

/// 画面キャプチャの対象タイプを表す列挙型
enum CaptureTargetType: String, CaseIterable, Sendable {
    /// ディスプレイ全体をキャプチャ
    case display = "display"
    /// 特定のウィンドウをキャプチャ
    case window = "window"

    /// UI表示用の名前
    var displayName: String {
        switch self {
        case .display: "ディスプレイ"
        case .window: "ウィンドウ"
        }
    }
}
