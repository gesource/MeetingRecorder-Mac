import Testing
import Foundation
@testable import MeetingRecorder

struct WindowInfoTests {

    @Test func displayNameShowsAppAndTitle() {
        let window = WindowInfo(id: 1, title: "Document.txt", appName: "TextEdit", appBundleID: "com.apple.TextEdit", width: 800, height: 600, isOnScreen: true)
        #expect(window.displayName == "TextEdit — Document.txt")
    }

    @Test func displayNameFallsBackToAppName() {
        let window = WindowInfo(id: 2, title: "", appName: "Finder", appBundleID: "com.apple.finder", width: 1024, height: 768, isOnScreen: true)
        #expect(window.displayName == "Finder")
    }

    @Test func identifiable() {
        let window1 = WindowInfo(id: 100, title: "A", appName: "App", appBundleID: "com.test", width: 800, height: 600, isOnScreen: true)
        let window2 = WindowInfo(id: 200, title: "B", appName: "App", appBundleID: "com.test", width: 800, height: 600, isOnScreen: true)
        #expect(window1.id != window2.id)
    }

    @Test func hashable() {
        let window1 = WindowInfo(id: 1, title: "Title", appName: "App", appBundleID: "com.test", width: 800, height: 600, isOnScreen: true)
        let window2 = WindowInfo(id: 1, title: "Title", appName: "App", appBundleID: "com.test", width: 800, height: 600, isOnScreen: true)
        #expect(window1 == window2)
    }
}
