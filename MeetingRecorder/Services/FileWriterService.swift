import Foundation
import OSLog

/// WAVファイル書き込みサービス（actor）
///
/// WAVファイルのヘッダー生成、データ書き込み、ファイナライズを管理します。
/// actorによりスレッドセーフな並行アクセスを実現します。
actor FileWriterService: FileWriterServiceProtocol {
    private var fileHandle: FileHandle?
    private var _totalBytesWritten: UInt64 = 0
    private var sampleRate: UInt32 = 48000
    private var channelCount: UInt16 = 2
    private var bitDepth: UInt16 = 16

    /// これまでに書き込まれた総バイト数
    var totalBytesWritten: UInt64 {
        _totalBytesWritten
    }

    func createFile(at url: URL, sampleRate: UInt32, channelCount: UInt16, bitDepth: UInt16) throws {
        self.sampleRate = sampleRate
        self.channelCount = channelCount
        self.bitDepth = bitDepth
        self._totalBytesWritten = 0

        let header = WAVHeader(
            sampleRate: sampleRate,
            channelCount: channelCount,
            bitDepth: bitDepth
        )

        let headerData = header.makeHeader(dataSize: 0)
        FileManager.default.createFile(atPath: url.path, contents: headerData)

        fileHandle = try FileHandle(forWritingTo: url)
        try fileHandle?.seek(toOffset: UInt64(WAVHeader.headerSize))

        AppLogger.file.info("Created WAV file: \(url.lastPathComponent)")
    }

    func writeData(_ data: Data) throws {
        guard let fileHandle else {
            throw RecordingError.fileWriteFailed(
                NSError(domain: "FileWriter", code: -1, userInfo: [NSLocalizedDescriptionKey: "File not open"])
            )
        }
        fileHandle.write(data)
        _totalBytesWritten += UInt64(data.count)
    }

    func finalize() throws {
        guard let fileHandle else { return }

        let dataSize = UInt32(min(_totalBytesWritten, UInt64(UInt32.max)))

        if _totalBytesWritten > UInt64(UInt32.max) {
            AppLogger.file.warning("WAV data size exceeds UInt32 max. File may not be fully compliant.")
        }

        try WAVHeader.updateSizes(fileHandle: fileHandle, dataSize: dataSize)
        try fileHandle.synchronize()
        try fileHandle.close()
        self.fileHandle = nil

        AppLogger.file.info("Finalized WAV file. Total data bytes: \(self._totalBytesWritten)")
    }
}
