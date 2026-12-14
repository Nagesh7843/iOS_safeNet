import XCTest
@testable import SafeNet

final class ManagedSettingsSyncTests: XCTestCase {

    func testAppGroupStoreExtensionEventQueue() {
        let suiteName = "com.safenet.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppGroupStore(defaults: defaults)
        let event = ActivityEventRecord(
            kind: .domainBlocked,
            title: "Blocked example.com",
            detail: "Rule triggered",
            source: "PacketTunnelExtension"
        )

        store.appendExtensionEvent(event)
        let drained = store.drainExtensionEvents()
        XCTAssertEqual(drained.count, 1)
        XCTAssertEqual(drained.first?.title, "Blocked example.com")
        XCTAssertTrue(store.drainExtensionEvents().isEmpty)
    }
}
