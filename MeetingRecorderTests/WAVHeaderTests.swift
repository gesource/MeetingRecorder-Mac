import Testing
import Foundation
@testable import MeetingRecorder

struct WAVHeaderTests {

    @Test func headerSize() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let data = header.makeHeader(dataSize: 0)
        #expect(data.count == 44)
    }

    @Test func riffChunkID() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let data = header.makeHeader(dataSize: 0)
        let chunkID = String(data: data[0..<4], encoding: .ascii)
        #expect(chunkID == "RIFF")
    }

    @Test func waveFormat() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let data = header.makeHeader(dataSize: 0)
        let format = String(data: data[8..<12], encoding: .ascii)
        #expect(format == "WAVE")
    }

    @Test func fmtSubchunk() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let data = header.makeHeader(dataSize: 0)
        let fmtID = String(data: data[12..<16], encoding: .ascii)
        #expect(fmtID == "fmt ")

        // Audio format (PCM = 1)
        let audioFormat = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 20, as: UInt16.self)
        }
        #expect(audioFormat == 1)

        // Channel count
        let channels = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 22, as: UInt16.self)
        }
        #expect(channels == 2)

        // Sample rate
        let sampleRate = data.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 24, as: UInt32.self)
        }
        #expect(sampleRate == 48000)

        // Byte rate: 48000 * 2 * 2 = 192000
        let byteRate = data.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 28, as: UInt32.self)
        }
        #expect(byteRate == 192000)

        // Block align: 2 * 2 = 4
        let blockAlign = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 32, as: UInt16.self)
        }
        #expect(blockAlign == 4)

        // Bits per sample
        let bitsPerSample = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 34, as: UInt16.self)
        }
        #expect(bitsPerSample == 16)
    }

    @Test func dataSubchunk() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let data = header.makeHeader(dataSize: 1000)
        let dataID = String(data: data[36..<40], encoding: .ascii)
        #expect(dataID == "data")

        let dataSize = data.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 40, as: UInt32.self)
        }
        #expect(dataSize == 1000)

        // RIFF size = dataSize + 36
        let riffSize = data.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 4, as: UInt32.self)
        }
        #expect(riffSize == 1036)
    }

    @Test func header24bit() {
        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 24)
        let data = header.makeHeader(dataSize: 0)

        let bitsPerSample = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 34, as: UInt16.self)
        }
        #expect(bitsPerSample == 24)

        // Byte rate: 48000 * 2 * 3 = 288000
        let byteRate = data.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 28, as: UInt32.self)
        }
        #expect(byteRate == 288000)

        // Block align: 2 * 3 = 6
        let blockAlign = data.withUnsafeBytes { ptr -> UInt16 in
            ptr.load(fromByteOffset: 32, as: UInt16.self)
        }
        #expect(blockAlign == 6)
    }

    @Test func updateSizes() throws {
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("test_wav_header_\(UUID().uuidString).wav")

        let header = WAVHeader(sampleRate: 48000, channelCount: 2, bitDepth: 16)
        let headerData = header.makeHeader(dataSize: 0)
        FileManager.default.createFile(atPath: testFile.path, contents: headerData)

        let fileHandle = try FileHandle(forWritingTo: testFile)
        try WAVHeader.updateSizes(fileHandle: fileHandle, dataSize: 5000)
        try fileHandle.close()

        let updatedData = try Data(contentsOf: testFile)

        let riffSize = updatedData.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 4, as: UInt32.self)
        }
        #expect(riffSize == 5036)

        let dataSize = updatedData.withUnsafeBytes { ptr -> UInt32 in
            ptr.load(fromByteOffset: 40, as: UInt32.self)
        }
        #expect(dataSize == 5000)

        try FileManager.default.removeItem(at: testFile)
    }
}
