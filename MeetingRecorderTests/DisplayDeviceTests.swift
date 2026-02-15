import Testing
import Foundation
@testable import MeetingRecorder

struct DisplayDeviceTests {

    @Test func displayNameIncludesResolution() {
        let device = DisplayDevice(id: 1, name: "Built-in Retina Display", width: 3024, height: 1964, isMain: false)
        #expect(device.displayName.contains("3024"))
        #expect(device.displayName.contains("1964"))
    }

    @Test func displayNameShowsMainLabel() {
        let device = DisplayDevice(id: 1, name: "Built-in Retina Display", width: 3024, height: 1964, isMain: true)
        #expect(device.displayName.contains("メイン"))
    }

    @Test func displayNameOmitsMainLabelForExternal() {
        let device = DisplayDevice(id: 2, name: "DELL U2723QE", width: 3840, height: 2160, isMain: false)
        #expect(!device.displayName.contains("メイン"))
    }

    @Test func identifiable() {
        let device1 = DisplayDevice(id: 1, name: "Display A", width: 1920, height: 1080, isMain: true)
        let device2 = DisplayDevice(id: 2, name: "Display B", width: 2560, height: 1440, isMain: false)
        #expect(device1.id != device2.id)
    }

    @Test func hashable() {
        let device1 = DisplayDevice(id: 1, name: "Display", width: 1920, height: 1080, isMain: true)
        let device2 = DisplayDevice(id: 1, name: "Display", width: 1920, height: 1080, isMain: true)
        #expect(device1 == device2)
    }
}
