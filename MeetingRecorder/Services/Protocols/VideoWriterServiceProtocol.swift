import Foundation
import CoreMedia
import CoreVideo

/// MP4ファイル書き込みサービスのプロトコル
///
/// H.264映像とAAC音声を含むMP4ファイルの作成、フレーム書き込み、
/// ファイナライズを提供します。
protocol VideoWriterServiceProtocol: Sendable {
    /// MP4ファイルを作成する
    func createFile(at url: URL, width: Int, height: Int, frameRate: Int, bitrate: Int) async throws
    /// 映像フレームを書き込む
    func writeVideoFrame(_ pixelBuffer: CVPixelBuffer, presentationTime: CMTime) async
    /// 音声サンプルを書き込む
    func writeAudioSamples(_ samples: [Float]) async
    /// 書き込みを一時停止する
    func pause() async
    /// 書き込みを再開する
    func resume() async
    /// ファイルをファイナライズする
    func finalize() async throws
}
