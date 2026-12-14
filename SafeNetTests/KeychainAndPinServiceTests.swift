import XCTest
@testable import SafeNet

final class KeychainAndPinServiceTests: XCTestCase {

    private final class MockKeychainStore: KeychainStorageProtocol, @unchecked Sendable {
        private var storage: [String: Data] = [:]

        func setData(_ data: Data, forKey key: String) throws {
            storage[key] = data
        }

        func data(forKey key: String) -> Data? {
            storage[key]
        }

        func deleteValue(forKey key: String) throws {
            storage.removeValue(forKey: key)
        }
    }

    private struct StubBiometrics: BiometricAuthenticating {
        var result: Bool
        func canEvaluateBiometrics() -> Bool { true }
        func authenticate(reason: String) async -> Bool { result }
    }

    func testConfigureAndVerifyPin() throws {
        let service = SecurityPinService(
            keychain: MockKeychainStore(),
            biometrics: StubBiometrics(result: true)
        )

        XCTAssertFalse(service.isPinConfigured)
        XCTAssertThrowsError(try service.configurePin("12"))
        XCTAssertThrowsError(try service.configurePin("abcd"))

        try service.configurePin("4829")
        XCTAssertTrue(service.isPinConfigured)
        XCTAssertTrue(service.verifyPin("4829"))
        XCTAssertFalse(service.verifyPin("0000"))

        try service.clearPin()
        XCTAssertFalse(service.isPinConfigured)
    }

    func testCooldownPersistenceLifecycle() throws {
        let service = SecurityPinService(
            keychain: MockKeychainStore(),
            biometrics: StubBiometrics(result: false)
        )
        let start = Date(timeIntervalSince1970: 1_700_000_000)

        try service.beginDeactivationCooldown(at: start)
        let active = service.currentCooldownStatus(now: start.addingTimeInterval(300))
        XCTAssertTrue(active.isActive)
        XCTAssertEqual(active.remainingSeconds, 300)

        try service.resetCooldown()
        let cleared = service.currentCooldownStatus(now: start.addingTimeInterval(300))
        XCTAssertFalse(cleared.isActive)
    }
}
