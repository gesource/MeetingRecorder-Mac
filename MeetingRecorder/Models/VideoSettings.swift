import Foundation

/// 映像解像度の設定を表す列挙型
enum VideoResolution: String, CaseIterable, Sendable {
    /// ディスプレイのフル解像度
    case full
    /// ディスプレイの1/2解像度
    case half
    /// 1920×1080（Full HD）
    case hd1080
    /// 1280×720（HD）
    case hd720

    /// UI表示用の名前
    var displayName: String {
        switch self {
        case .full: "フル解像度"
        case .half: "1/2解像度"
        case .hd1080: "1920×1080"
        case .hd720: "1280×720"
        }
    }

    /// ディスプレイサイズに基づいて実際の映像サイズを計算する
    /// - Parameter displaySize: ディスプレイのサイズ
    /// - Returns: 幅と高さのタプル（H.264エンコード用に偶数に調整済み）
    func dimensions(for displaySize: CGSize) -> (width: Int, height: Int) {
        switch self {
        case .full:
            return (Int(displaySize.width), Int(displaySize.height))
        case .half:
            let w = Int(displaySize.width) / 2
            let h = Int(displaySize.height) / 2
            // Ensure even dimensions for H.264
            return (w & ~1, h & ~1)
        case .hd1080:
            return (1920, 1080)
        case .hd720:
            return (1280, 720)
        }
    }
}

/// 映像フレームレートの設定を表す列挙型
enum VideoFrameRate: Int, CaseIterable, Sendable {
    case fps5 = 5
    case fps10 = 10
    case fps15 = 15
    case fps24 = 24
    case fps30 = 30
    case fps60 = 60

    var displayName: String {
        "\(rawValue) FPS"
    }
}

/// 映像ビットレートの設定を表す列挙型
enum VideoBitrate: Int, CaseIterable, Sendable {
    case low = 2_000_000
    case medium = 5_000_000
    case high = 10_000_000
    case veryHigh = 20_000_000

    var displayName: String {
        switch self {
        case .low: "2 Mbps (低)"
        case .medium: "5 Mbps (中)"
        case .high: "10 Mbps (高)"
        case .veryHigh: "20 Mbps (最高)"
        }
    }
}
