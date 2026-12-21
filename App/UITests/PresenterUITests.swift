import XCTest

/// Drives the presenter without a microphone: open a script, practise with a simulated speaker,
/// check a stray dock tap only hints, stop with a hold, and leave. Screenshots are kept for review in both orientations.
final class PresenterUITests: XCTestCase {
    @MainActor func testPracticeRun() throws {
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            let app = XCUIApplication()
            app.launch()
            XCUIDevice.shared.orientation = orientation
            sleep(1)  // let the rotation finish, or the first tap is lost
            let name = orientation == .portrait ? "portrait" : "landscape"

            app.staticTexts["Sample talk"].firstMatch.tap()
            app.buttons["Present"].tap()
            XCTAssertTrue(app.staticTexts["Mic off"].waitForExistence(timeout: 5))
            keep("\(name) presenter")

            app.buttons["Settings"].tap()
            keep("\(name) settings")
            let clean = app.buttons["Clean read"]
            for _ in 0..<8 where !clean.isHittable { app.collectionViews.firstMatch.swipeUp() }
            clean.tap()
            XCTAssertTrue(app.staticTexts["Following (simulated)"].waitForExistence(timeout: 5))
            sleep(6)
            keep("\(name) simulating")
            app.buttons["Next section"].tap()
            XCTAssertTrue(app.staticTexts["Hold to go to the next section."].waitForExistence(timeout: 2))

            app.buttons["Stop simulation"].press(forDuration: 0.8)
            XCTAssertTrue(app.staticTexts["Mic off"].waitForExistence(timeout: 5))
            app.buttons["Back to scripts"].tap()
            XCTAssertTrue(app.buttons["Present"].waitForExistence(timeout: 5))
            app.terminate()
        }
    }

    @MainActor private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
