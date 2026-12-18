import AppKit
import Testing
@testable import UserInterface

@MainActor
struct TouchBarRunnerPickerViewTests {
    @Test
    func clampedOffset_clamps_toContentRange() {
        #expect(TouchBarRunnerPickerView.clampedOffset(
            -10,
            contentWidth: 500,
            viewportWidth: 631
        ) == 0)
        #expect(TouchBarRunnerPickerView.clampedOffset(
            100,
            contentWidth: 500,
            viewportWidth: 631
        ) == 0)
        #expect(TouchBarRunnerPickerView.clampedOffset(
            400,
            contentWidth: 900,
            viewportWidth: 631
        ) == 269)
    }

    @Test
    func runnerID_resolvesTouchPositionAcrossScrollOffset() {
        let picker = TouchBarRunnerPickerView(
            items: [
                (id: "cat", view: NSView()),
                (id: "dog", view: NSView()),
                (id: "slime", view: NSView()),
            ],
            offset: 56
        )
        #expect(picker.runnerID(atX: 0) == "dog")
        #expect(picker.runnerID(atX: 48) == "dog")
        #expect(picker.runnerID(atX: 49) == nil)
        #expect(picker.runnerID(atX: 56) == "slime")
    }
}
