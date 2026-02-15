import Foundation

/// 音声ミキシングサービスのプロトコル
///
/// マイクとシステムオーディオの音声をミックスし、ファイル書き込みと
/// 映像エンコーダーへの音声提供を行います。
protocol AudioMixerServiceProtocol: Sendable {
    /// マイク音声を受信する
    func receiveMicrophoneAudio(_ samples: [Float]) async
    /// システムオーディオを受信する
    func receiveSystemAudio(_ samples: [Float]) async
    /// ミキシングを開始する
    func start(fileWriter: any FileWriterServiceProtocol, bitDepth: BitDepth, microphoneEnabled: Bool, videoWriter: (any VideoWriterServiceProtocol)?) async
    /// ミキシングを停止する
    func stop() async
    /// ミキシングを一時停止する
    func pause() async
    /// ミキシングを再開する
    func resume() async
}
