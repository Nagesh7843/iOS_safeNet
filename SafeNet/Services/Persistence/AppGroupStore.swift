import Foundation

/// Shared App Group storage allowing the main SafeNet app and its iOS App Extensions
/// (DeviceActivityMonitor, ShieldConfiguration, ShieldAction, PacketTunnel) to stay synchronized.
public final class AppGroupStore: @unchecked Sendable {
    public static let suiteName = "group.com.safenet.ios"

    private enum Keys {
        static let isProtectionActive = "safenet.protection.active"
        static let isStrictLockEnabled = "safenet.protection.strictLock"
        static let isDenyAppRemovalEnabled = "safenet.protection.denyAppRemoval"
        static let enabledCategories = "safenet.categories.enabled"
        static let customBlockedDomains = "safenet.domains.blocked"
        static let allowlistedDomains = "safenet.domains.allowlisted"
        static let schedulePolicy = "safenet.schedule.policy"
        static let selectionData = "safenet.familyControls.selection"
        static let upstreamProvider = "safenet.dns.upstreamProvider"
        static let appearancePreference = "safenet.ui.appearance"
        static let streakStartTimestamp = "safenet.streak.startTimestamp"
        static let longestStreakDays = "safenet.streak.longestDays"
        static let biometricUnlockEnabled = "safenet.security.biometricsEnabled"
        static let extensionEvents = "safenet.extension.events"
    }

    private let defaults: UserDefaults
    private let lock = NSLock()

    public init(defaults: UserDefaults = UserDefaults(suiteName: AppGroupStore.suiteName) ?? .standard) {
        self.defaults = defaults
    }

    public var isProtectionActive: Bool {
        get { lock.withLock { defaults.bool(forKey: Keys.isProtectionActive) } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.isProtectionActive) } }
    }

    public var isStrictLockEnabled: Bool {
        get { lock.withLock { defaults.bool(forKey: Keys.isStrictLockEnabled) } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.isStrictLockEnabled) } }
    }

    public var isDenyAppRemovalEnabled: Bool {
        get {
            lock.withLock {
                if defaults.object(forKey: Keys.isDenyAppRemovalEnabled) == nil {
                    return true
                }
                return defaults.bool(forKey: Keys.isDenyAppRemovalEnabled)
            }
        }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.isDenyAppRemovalEnabled) } }
    }

    public var biometricUnlockEnabled: Bool {
        get { lock.withLock { defaults.bool(forKey: Keys.biometricUnlockEnabled) } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.biometricUnlockEnabled) } }
    }

    public var enabledCategories: Set<BlockCategory> {
        get {
            lock.withLock {
                guard let rawValues = defaults.stringArray(forKey: Keys.enabledCategories) else {
                    return Set(BlockCategory.allCases.filter(\.defaultEnabled))
                }
                return Set(rawValues.compactMap(BlockCategory.init(rawValue:)))
            }
        }
        set {
            lock.withLock {
                defaults.set(newValue.map(\.rawValue), forKey: Keys.enabledCategories)
            }
        }
    }

    public var customBlockedDomains: [String] {
        get { lock.withLock { defaults.stringArray(forKey: Keys.customBlockedDomains) ?? [] } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.customBlockedDomains) } }
    }

    public var allowlistedDomains: [String] {
        get {
            lock.withLock {
                defaults.stringArray(forKey: Keys.allowlistedDomains) ?? DomainPolicyEngine.defaultAllowlistDomains
            }
        }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.allowlistedDomains) } }
    }

    public var schedulePolicy: SchedulePolicy {
        get {
            lock.withLock {
                guard let data = defaults.data(forKey: Keys.schedulePolicy),
                      let decoded = try? JSONDecoder().decode(SchedulePolicy.self, from: data) else {
                    return SchedulePolicy()
                }
                return decoded
            }
        }
        set {
            lock.withLock {
                if let encoded = try? JSONEncoder().encode(newValue) {
                    defaults.set(encoded, forKey: Keys.schedulePolicy)
                }
            }
        }
    }

    public var familyActivitySelectionData: Data? {
        get { lock.withLock { defaults.data(forKey: Keys.selectionData) } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.selectionData) } }
    }

    public var upstreamDnsOption: UpstreamDnsOption {
        get {
            lock.withLock {
                guard let raw = defaults.string(forKey: Keys.upstreamProvider),
                      let parsed = UpstreamDnsOption(rawValue: raw) else {
                    return .cloudflareFamily
                }
                return parsed
            }
        }
        set { lock.withLock { defaults.set(newValue.rawValue, forKey: Keys.upstreamProvider) } }
    }

    public var appearancePreference: AppearancePreference {
        get {
            lock.withLock {
                guard let raw = defaults.string(forKey: Keys.appearancePreference),
                      let parsed = AppearancePreference(rawValue: raw) else {
                    return .system
                }
                return parsed
            }
        }
        set { lock.withLock { defaults.set(newValue.rawValue, forKey: Keys.appearancePreference) } }
    }

    public var streakStartDate: Date {
        get {
            lock.withLock {
                let ts = defaults.double(forKey: Keys.streakStartTimestamp)
                if ts <= 0 {
                    let now = Date()
                    defaults.set(now.timeIntervalSince1970, forKey: Keys.streakStartTimestamp)
                    return now
                }
                return Date(timeIntervalSince1970: ts)
            }
        }
        set {
            lock.withLock {
                defaults.set(newValue.timeIntervalSince1970, forKey: Keys.streakStartTimestamp)
            }
        }
    }

    public var longestStreakDays: Int {
        get { lock.withLock { defaults.integer(forKey: Keys.longestStreakDays) } }
        set { lock.withLock { defaults.set(newValue, forKey: Keys.longestStreakDays) } }
    }

    public func appendExtensionEvent(_ event: ActivityEventRecord) {
        lock.withLock {
            var current = loadExtensionEventsLocked()
            current.insert(event, at: 0)
            if current.count > 100 {
                current = Array(current.prefix(100))
            }
            if let encoded = try? JSONEncoder().encode(current) {
                defaults.set(encoded, forKey: Keys.extensionEvents)
            }
        }
    }

    public func drainExtensionEvents() -> [ActivityEventRecord] {
        lock.withLock {
            let events = loadExtensionEventsLocked()
            defaults.removeObject(forKey: Keys.extensionEvents)
            return events
        }
    }

    private func loadExtensionEventsLocked() -> [ActivityEventRecord] {
        guard let data = defaults.data(forKey: Keys.extensionEvents),
              let decoded = try? JSONDecoder().decode([ActivityEventRecord].self, from: data) else {
            return []
        }
        return decoded
    }
}
