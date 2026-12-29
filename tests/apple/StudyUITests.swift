import XCTest

final class StudyUITests: XCTestCase {
    func testGreetingAndResume() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Sa fadla"].waitForExistence(timeout: 20))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["What does this mean?"].waitForExistence(timeout: 8))
        app.buttons["Hello"].tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 8))
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) ||
                      app.state == .runningBackgroundSuspended)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 15))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Chivrassha"].waitForExistence(timeout: 8))
    }
}
