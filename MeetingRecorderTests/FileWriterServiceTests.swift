import Testing
import Foundation
@testable import MeetingRecorder

struct FileWriterServiceTests {

    @Test func createAndWriteFile() async throws {
        let writer = FileWriterService()
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("test_writer_\(UUID().uuidString).wav")

        try await writer.createFile(at: testFile, sampleRate: 48000, channelCount: 2, bitDepth: 16)

        let testData = Data(repeating: 0x42, count: 1000)
        try await writer.writeData(testData)

        let bytesWritten = await writer.totalBytesWritten
        #expect(bytesWritten == 1000)

        try await writer.finalize()

        // Verify file exists and has correct size (44 header + 1000 data)
        let fileData = try Data(contentsOf: testFile)
        #expect(fileData.count == 1044)

        // Verify RIFF header
        let riffID = String(data: fileData[0..<4], encoding: .ascii)
        #expect(riffID == "RIFF")

        // Verify RIFF size = dataSize + 36
        let riffSize = fileData.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 4, as: UInt32.self)
        }
        #expect(riffSize == 1036)

        // Verify data chunk size
        let dataSize = fileData.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 40, as: UInt32.self)
        }
        #expect(dataSize == 1000)

        try FileManager.default.removeItem(at: testFile)
    }

    @Test func multipleWrites() async throws {
        let writer = FileWriterService()
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("test_multi_\(UUID().uuidString).wav")

        try await writer.createFile(at: testFile, sampleRate: 48000, channelCount: 2, bitDepth: 16)

        let chunk1 = Data(repeating: 0x10, count: 500)
        let chunk2 = Data(repeating: 0x20, count: 300)
        let chunk3 = Data(repeating: 0x30, count: 200)

        try await writer.writeData(chunk1)
        try await writer.writeData(chunk2)
        try await writer.writeData(chunk3)

        let bytesWritten = await writer.totalBytesWritten
        #expect(bytesWritten == 1000)

        try await writer.finalize()

        let fileData = try Data(contentsOf: testFile)
        #expect(fileData.count == 1044)

        try FileManager.default.removeItem(at: testFile)
    }

    @Test func twentyFourBitFile() async throws {
        let writer = FileWriterService()
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("test_24bit_\(UUID().uuidString).wav")

        try await writer.createFile(at: testFile, sampleRate: 48000, channelCount: 2, bitDepth: 24)

        let testData = Data(repeating: 0x55, count: 600)
        try await writer.writeData(testData)
        try await writer.finalize()

        let fileData = try Data(contentsOf: testFile)

        // Verify 24-bit format in header
        let bitsPerSample = fileData.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 34, as: UInt16.self)
        }
        #expect(bitsPerSample == 24)

        // Byte rate: 48000 * 2 * 3 = 288000
        let byteRate = fileData.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 28, as: UInt32.self)
        }
        #expect(byteRate == 288000)

        try FileManager.default.removeItem(at: testFile)
    }
}
