import XCTest

final class SafeNetUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTabNavigationAndPrimaryProtectionButtonPresent() throws {
        let app = XCUIApplication()
        app.launch()

        let homeTab = app.buttons["tab_home"]
        XCTAssertTrue(homeTab.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["primary_protection_button"].exists)

        let tabs = ["tab_protection", "tab_blocklists", "tab_activity", "tab_settings", "tab_home"]
        for identifier in tabs {
            let tabButton = app.buttons[identifier]
            XCTAssertTrue(tabButton.exists, "Missing tab \(identifier)")
            tabButton.tap()
        }
    }
}
