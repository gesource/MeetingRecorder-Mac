import Foundation
import AppKit
import OSLog

struct FileManagerService {
    static func generateBaseName(prefix: String = "recording") -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return "\(prefix)_\(formatter.string(from: Date()))"
    }

    static func generateFileName(prefix: String = "recording") -> String {
        generateBaseName(prefix: prefix) + ".wav"
    }

    static func availableDiskSpaceMB(at url: URL) -> Int64 {
        do {
            let values = try url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            let bytes = values.volumeAvailableCapacityForImportantUsage ?? 0
            return bytes / (1024 * 1024)
        } catch {
            AppLogger.file.error("Failed to check disk space: \(error.localizedDescription)")
            return 0
        }
    }

    static func hasSufficientDiskSpace(at url: URL, minimumMB: Int64 = 1024) -> Bool {
        availableDiskSpaceMB(at: url) >= minimumMB
    }

    static func openInFinder(url: URL) {
        NSWorkspace.shared.open(url)
    }

    static func revealInFinder(fileURL: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([fileURL])
    }

    static func formatFileSize(_ bytes: UInt64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}
