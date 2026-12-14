import XCTest
#if canImport(SafeNetCore)
@testable import SafeNetCore
#else
@testable import SafeNet
#endif

final class DomainPolicyEngineTests: XCTestCase {

    func testNormalizeDomainStripsSchemeWwwPortPathAndDot() {
        XCTAssertEqual(
            DomainPolicyEngine.normalizeDomain("  HTTPS://www.Example.COM:8443/path/to/page?x=1. "),
            "example.com"
        )
        XCTAssertEqual(
            DomainPolicyEngine.normalizeDomain("www.www.sub.domain.org."),
            "sub.domain.org"
        )
    }

    func testValidHostRejectsInvalidStrings() {
        XCTAssertTrue(DomainPolicyEngine.isValidHost("example.com"))
        XCTAssertTrue(DomainPolicyEngine.isValidHost("sub.domain.co.uk"))
        XCTAssertFalse(DomainPolicyEngine.isValidHost("localhost"))
        XCTAssertFalse(DomainPolicyEngine.isValidHost("-bad.com"))
        XCTAssertFalse(DomainPolicyEngine.isValidHost("bad host.com"))
        XCTAssertFalse(DomainPolicyEngine.isValidHost(""))
    }

    func testAllowlistOverridesBlocklistForExactAndSubdomains() {
        let engine = DomainPolicyEngine(
            blockedRules: [
                DomainRule(domain: "wikipedia.org", category: .adult, isEnabled: true),
                DomainRule(domain: "blocked.example", category: .adult, isEnabled: true)
            ],
            allowlistDomains: ["wikipedia.org"],
            enabledCategories: [.adult]
        )

        XCTAssertEqual(engine.evaluate("en.wikipedia.org").decision, .allow)
        let blocked = engine.evaluate("sub.blocked.example")
        XCTAssertEqual(blocked.decision, .block)
        XCTAssertEqual(blocked.matchedCategory, .adult)
    }

    func testDisabledCategoryAllowsMatchingDomain() {
        var engine = DomainPolicyEngine(
            blockedRules: [
                DomainRule(domain: "bet365.com", category: .gambling, isEnabled: true)
            ],
            allowlistDomains: [],
            enabledCategories: [.adult]
        )

        XCTAssertEqual(engine.evaluate("bet365.com").decision, .allow)
        engine.enabledCategories.insert(.gambling)
        XCTAssertEqual(engine.evaluate("bet365.com").decision, .block)
    }

    func testManagedSettingsWebDomainLimitPrioritizesCustomRules() {
        let builtIns = (0..<60).map {
            DomainRule(domain: "builtin\($0).test", category: .adult, isEnabled: true, isBuiltIn: true)
        }
        let custom = [
            DomainRule(domain: "custom-priority.test", category: .adult, isEnabled: true, isBuiltIn: false)
        ]

        let engine = DomainPolicyEngine(
            blockedRules: builtIns + custom,
            allowlistDomains: [],
            enabledCategories: [.adult]
        )

        let exported = engine.managedSettingsWebDomainStrings()
        XCTAssertEqual(exported.count, DomainPolicyEngine.maxManagedSettingsWebDomains)
        XCTAssertEqual(exported.first, "custom-priority.test")
    }
}
