import Foundation

/// ディスプレイデバイスの情報を表す構造体
struct DisplayDevice: Identifiable, Hashable, Sendable {
    /// ディスプレイID
    let id: UInt32
    /// ディスプレイ名
    let name: String
    /// 横幅（ピクセル）
    let width: Int
    /// 高さ（ピクセル）
    let height: Int
    /// メインディスプレイかどうか
    let isMain: Bool

    /// UI表示用の名前（メインディスプレイの場合は「— メイン」が付く）
    var displayName: String {
        let label = "\(name) (\(width)×\(height))"
        return isMain ? "\(label) — メイン" : label
    }
}
