import Foundation

/// ウィンドウ情報を表す構造体
struct WindowInfo: Identifiable, Hashable, Sendable {
    /// ウィンドウID
    let id: UInt32
    /// ウィンドウのタイトル
    let title: String
    /// アプリケーション名
    let appName: String
    /// アプリケーションのBundle ID
    let appBundleID: String
    /// 横幅（ピクセル）
    let width: Int
    /// 高さ（ピクセル）
    let height: Int
    /// 画面に表示されているかどうか
    let isOnScreen: Bool

    /// UI表示用の名前（アプリ名 — ウィンドウタイトル形式）
    var displayName: String {
        if title.isEmpty { return appName }
        return "\(appName) — \(title)"
    }
}
