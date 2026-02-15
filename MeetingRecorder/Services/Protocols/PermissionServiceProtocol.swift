import Foundation

/// システム権限管理サービスのプロトコル
///
/// マイクと画面収録の権限をチェック・リクエストします。
protocol PermissionServiceProtocol: Sendable {
    /// マイク権限をリクエストする
    /// - Returns: 権限が許可された場合はtrue
    func requestMicrophonePermission() async -> Bool
    /// 画面収録権限をチェックする
    /// - Returns: 権限が許可されている場合はtrue
    func checkScreenCapturePermission() async -> Bool
}
