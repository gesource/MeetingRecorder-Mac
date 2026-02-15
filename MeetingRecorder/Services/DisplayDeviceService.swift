import AppKit
import CoreGraphics
import OSLog

@Observable
final class DisplayDeviceService {
    private(set) var availableDisplays: [DisplayDevice] = []
    private var observer: NSObjectProtocol?

    init() {
        refreshDisplays()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in self?.refreshDisplays() }
    }

    deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }

    func refreshDisplays() {
        availableDisplays = NSScreen.screens.compactMap { screen in
            guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            let id = CGDirectDisplayID(screenNumber.uint32Value)
            return DisplayDevice(
                id: id,
                name: screen.localizedName,
                width: Int(screen.frame.width * screen.backingScaleFactor),
                height: Int(screen.frame.height * screen.backingScaleFactor),
                isMain: CGDisplayIsMain(id) != 0
            )
        }
        AppLogger.video.info("Found \(self.availableDisplays.count) displays")
    }
}
