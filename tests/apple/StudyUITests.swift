import XCTest

final class StudyUITests: XCTestCase {
    func testGreetingAndResume() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Sa fadla"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Listen"].exists)
        XCTAssertTrue(app.buttons["Slow 0.75×"].exists)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["What does this mean?"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Listen"].exists)
        app.buttons["Hello"].tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Listen"].exists)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 20) ||
                      app.state == .runningBackgroundSuspended)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 15))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Chivrassha"].waitForExistence(timeout: 8))
        app.buttons["Practise speaking"].tap()
        XCTAssertTrue(app.buttons["Record"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Download audio"].waitForExistence(timeout: 8))
        app.buttons["From memory"].tap()
        XCTAssertTrue(app.buttons["Reveal phrase"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["Chivrassha"].exists)
        app.buttons["Reveal phrase"].tap()
        XCTAssertTrue(app.staticTexts["Chivrassha"].waitForExistence(timeout: 8))
        app.buttons["Next phrase"].tap()
        app.buttons["Reveal phrase"].tap()
        XCTAssertTrue(app.staticTexts["Ru cheshah"].waitForExistence(timeout: 8))
    }
}
