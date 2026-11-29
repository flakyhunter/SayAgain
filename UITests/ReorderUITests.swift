import SayAgainKit
import XCTest

final class ReorderUITests: InterviewPracticeUITestCase {
    private func isAbove(_ first: XCUIElement, _ second: XCUIElement) -> Bool {
        first.frame.midY < second.frame.midY
    }

    func testDraggingACardChangesTheOrderAndSettingsCanResetIt() {
        let app = launchApp()
        let home = HomeScreen(app: app).waitUntilShown()
        let intro = home.categoryRow(.intro)
        let behavioural = home.categoryRow(.behavioural)
        XCTAssertTrue(isAbove(intro, behavioural), "Default order: intro before behavioural")

        // Hold the card until it lifts, drag it slowly onto the one above and hold there,
        // so the drop target sees the drag even on a slow CI simulator. On the GitHub runner
        // the system sometimes drops the gesture before the lift, so a missed drag is tried
        // again (up to three times); the order itself is still checked strictly below.
        let moved = NSPredicate { _, _ in behavioural.frame.midY < intro.frame.midY }
        for _ in 1...3 {
            behavioural.press(
                forDuration: 1.5,
                thenDragTo: intro,
                withVelocity: .slow,
                thenHoldForDuration: 1.0
            )
            let landed = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 5)
            if landed == .completed { break }
        }
        XCTAssertTrue(isAbove(behavioural, intro), "Dragging behavioural onto intro puts it first")

        home.settingsButton.tap()
        let settings = SettingsScreen(app: app).waitUntilShown()
        settings.resetOrderButton.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(home.startButton.waitForExistence(timeout: 5))
        XCTAssertTrue(isAbove(intro, behavioural), "Reset brings back the default order")
    }
}
