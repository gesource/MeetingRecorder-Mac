import Foundation

/// WAVファイル書き込みサービスのプロトコル
///
/// WAVファイルの作成、データ書き込み、ファイナライズを提供します。
protocol FileWriterServiceProtocol: Sendable {
    /// WAVファイルを作成する
    func createFile(at url: URL, sampleRate: UInt32, channelCount: UInt16, bitDepth: UInt16) async throws
    /// 音声データを書き込む
    func writeData(_ data: Data) async throws
    /// ファイルをファイナライズする（ヘッダーのサイズ情報を更新）
    func finalize() async throws
    /// これまでに書き込まれた総バイト数
    var totalBytesWritten: UInt64 { get async }
}
