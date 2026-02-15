import Foundation

/// オーディオデバイス（マイクなど）を表す構造体
struct AudioDevice: Identifiable, Hashable, Sendable {
    /// デバイスの一意な識別子
    let id: String
    /// デバイスの表示名
    let name: String
    /// デフォルトデバイスかどうか
    let isDefault: Bool

    /// 内蔵マイクを表す定数
    static let builtInMicrophone = AudioDevice(
        id: "built-in-mic",
        name: "内蔵マイク",
        isDefault: true
    )
}
