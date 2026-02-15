import Foundation
@testable import MeetingRecorder

actor MockFileWriterService: FileWriterServiceProtocol {
    var createdFileURL: URL?
    var writtenData: [Data] = []
    var isFinalized = false
    var shouldThrowOnWrite = false
    private var _totalBytesWritten: UInt64 = 0

    var totalBytesWritten: UInt64 {
        _totalBytesWritten
    }

    func createFile(at url: URL, sampleRate: UInt32, channelCount: UInt16, bitDepth: UInt16) throws {
        createdFileURL = url
        writtenData = []
        isFinalized = false
        _totalBytesWritten = 0
    }

    func writeData(_ data: Data) throws {
        if shouldThrowOnWrite {
            throw RecordingError.fileWriteFailed(
                NSError(domain: "Mock", code: -1, userInfo: nil)
            )
        }
        writtenData.append(data)
        _totalBytesWritten += UInt64(data.count)
    }

    func finalize() throws {
        isFinalized = true
    }
}
