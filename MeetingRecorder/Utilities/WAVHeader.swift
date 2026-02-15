import Foundation

/// WAVファイルのヘッダーを生成・更新する構造体
///
/// PCM形式のWAVファイルヘッダー（44バイト）を生成し、
/// 録音完了後にファイルサイズを更新する機能を提供します。
struct WAVHeader {
    /// サンプリングレート（Hz）
    let sampleRate: UInt32
    /// チャンネル数
    let channelCount: UInt16
    /// ビット深度
    let bitDepth: UInt16

    /// バイトレート（1秒あたりのバイト数）
    private var byteRate: UInt32 {
        sampleRate * UInt32(channelCount) * UInt32(bitDepth / 8)
    }

    /// ブロックアライメント（1フレームのバイト数）
    private var blockAlign: UInt16 {
        channelCount * (bitDepth / 8)
    }

    /// WAVヘッダーのサイズ（バイト）
    static let headerSize: UInt32 = 44

    /// WAVヘッダーを生成する
    /// - Parameter dataSize: 音声データのサイズ（バイト）。デフォルトは0
    /// - Returns: 44バイトのヘッダーデータ
    func makeHeader(dataSize: UInt32 = 0) -> Data {
        var header = Data(capacity: 44)

        // RIFF chunk
        header.append(contentsOf: "RIFF".utf8)                        // offset 0: ChunkID
        let riffSize = dataSize + 36
        header.append(contentsOf: withUnsafeBytes(of: riffSize.littleEndian) { Array($0) })  // offset 4: ChunkSize
        header.append(contentsOf: "WAVE".utf8)                        // offset 8: Format

        // fmt sub-chunk
        header.append(contentsOf: "fmt ".utf8)                        // offset 12: Subchunk1ID
        let fmtSize: UInt32 = 16
        header.append(contentsOf: withUnsafeBytes(of: fmtSize.littleEndian) { Array($0) })   // offset 16: Subchunk1Size
        let audioFormat: UInt16 = 1 // PCM
        header.append(contentsOf: withUnsafeBytes(of: audioFormat.littleEndian) { Array($0) }) // offset 20: AudioFormat
        header.append(contentsOf: withUnsafeBytes(of: channelCount.littleEndian) { Array($0) }) // offset 22: NumChannels
        header.append(contentsOf: withUnsafeBytes(of: sampleRate.littleEndian) { Array($0) })  // offset 24: SampleRate
        header.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })    // offset 28: ByteRate
        header.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })  // offset 32: BlockAlign
        header.append(contentsOf: withUnsafeBytes(of: bitDepth.littleEndian) { Array($0) })    // offset 34: BitsPerSample

        // data sub-chunk
        header.append(contentsOf: "data".utf8)                        // offset 36: Subchunk2ID
        header.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })   // offset 40: Subchunk2Size

        return header
    }

    /// 録音完了後にWAVファイルのサイズ情報を更新する
    /// - Parameters:
    ///   - fileHandle: 更新対象のファイルハンドル
    ///   - dataSize: 実際の音声データサイズ（バイト）
    static func updateSizes(fileHandle: FileHandle, dataSize: UInt32) throws {
        let riffSize = dataSize + 36

        // Update RIFF chunk size at offset 4
        try fileHandle.seek(toOffset: 4)
        fileHandle.write(Data(withUnsafeBytes(of: riffSize.littleEndian) { Data($0) }))

        // Update data chunk size at offset 40
        try fileHandle.seek(toOffset: 40)
        fileHandle.write(Data(withUnsafeBytes(of: dataSize.littleEndian) { Data($0) }))
    }
}
