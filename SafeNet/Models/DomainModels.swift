import Foundation

// MARK: - Core Domain Models (Pure Foundation, Sendable under Swift 6)

public enum ProtectionState: String, Codable, Sendable, CaseIterable {
    case protected
    case authorizing
    case inactive
    case permissionRequired
    case degraded

    public var title: String {
        switch self {
        case .protected:
            return "Protected"
        case .authorizing:
            return "Applying"
        case .inactive:
            return "Inactive"
        case .permissionRequired:
            return "Setup Required"
        case .degraded:
            return "Partial"
        }
    }

    public var isActive: Bool {
        self == .protected || self == .degraded
    }
}

public enum FamilyControlsAuthState: String, Codable, Sendable {
    case notDetermined
    case denied
    case approved
    case unavailable

    public var displayLabel: String {
        switch self {
        case .notDetermined: return "Not Requested"
        case .denied: return "Denied"
        case .approved: return "Authorized"
        case .unavailable: return "Requires Entitlement"
        }
    }
}

public enum NetworkFilterCapabilityState: String, Codable, Sendable {
    case inactive
    case active
    case requiresEntitlement
    case permissionDenied
    case unsupported

    public var displayLabel: String {
        switch self {
        case .inactive: return "Ready (Off)"
        case .active: return "DNS Tunnel Active"
        case .requiresEntitlement: return "Requires Apple NE Entitlement"
        case .permissionDenied: return "Profile Denied"
        case .unsupported: return "Unsupported"
        }
    }
}

public enum BlockCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case adult = "Adult Content"
    case malware = "Malware & Phishing"
    case gambling = "Gambling"
    case socialMedia = "Social Media"
    case shortFormVideo = "Short-Form Feeds"

    public var id: String { rawValue }

    public var defaultEnabled: Bool {
        switch self {
        case .adult, .malware:
            return true
        case .gambling, .socialMedia, .shortFormVideo:
            return false
        }
    }

    public var subtitle: String {
        switch self {
        case .adult:
            return "Apple AutoFilter plus explicit domain rules"
        case .malware:
            return "Known malicious and credential-harvesting hosts"
        case .gambling:
            return "Betting and online casino domains"
        case .socialMedia:
            return "High-distraction social platforms"
        case .shortFormVideo:
            return "Short-form video feed endpoints"
        }
    }

    public var systemImage: String {
        switch self {
        case .adult: return "hand.raised.fill"
        case .malware: return "ant.fill"
        case .gambling: return "dice.fill"
        case .socialMedia: return "bubble.left.and.bubble.right.fill"
        case .shortFormVideo: return "play.rectangle.fill"
        }
    }
}

public struct DomainRule: Codable, Sendable, Identifiable, Hashable {
    public let id: UUID
    public var domain: String
    public var category: BlockCategory
    public var isEnabled: Bool
    public var isBuiltIn: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        domain: String,
        category: BlockCategory = .adult,
        isEnabled: Bool = true,
        isBuiltIn: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.domain = DomainPolicyEngine.normalizeDomain(domain)
        self.category = category
        self.isEnabled = isEnabled
        self.isBuiltIn = isBuiltIn
        self.createdAt = createdAt
    }
}

public struct AllowlistEntry: Codable, Sendable, Identifiable, Hashable {
    public let id: UUID
    public var domain: String
    public var note: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        domain: String,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.domain = DomainPolicyEngine.normalizeDomain(domain)
        self.note = note
        self.createdAt = createdAt
    }
}

public enum FilterDecision: String, Codable, Sendable, Equatable {
    case allow
    case block
}

public struct DomainEvaluationResult: Sendable, Equatable {
    public let normalizedDomain: String
    public let decision: FilterDecision
    public let matchedCategory: BlockCategory?
    public let matchedRule: String?

    public init(
        normalizedDomain: String,
        decision: FilterDecision,
        matchedCategory: BlockCategory? = nil,
        matchedRule: String? = nil
    ) {
        self.normalizedDomain = normalizedDomain
        self.decision = decision
        self.matchedCategory = matchedCategory
        self.matchedRule = matchedRule
    }
}

public struct SchedulePolicy: Codable, Sendable, Equatable {
    public var isEnabled: Bool
    public var startHour: Int
    public var startMinute: Int
    public var endHour: Int
    public var endMinute: Int
    public var strictLockDuringWindow: Bool

    public init(
        isEnabled: Bool = false,
        startHour: Int = 22,
        startMinute: Int = 0,
        endHour: Int = 7,
        endMinute: Int = 0,
        strictLockDuringWindow: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.strictLockDuringWindow = strictLockDuringWindow
    }
}

public enum ActivityEventKind: String, Codable, Sendable, CaseIterable {
    case protectionActivated = "Protection Activated"
    case protectionDeactivated = "Protection Deactivated"
    case domainBlocked = "Domain Blocked"
    case appShielded = "App Shielded"
    case scheduleStarted = "Scheduled Guard Started"
    case scheduleEnded = "Scheduled Guard Ended"
    case authorizationChanged = "Permission Updated"
    case pinChallenge = "Security Verification"
    case shieldInteraction = "Shield Prompt"

    public var systemImage: String {
        switch self {
        case .protectionActivated: return "checkmark.shield.fill"
        case .protectionDeactivated: return "shield.slash.fill"
        case .domainBlocked: return "hand.raised.fill"
        case .appShielded: return "lock.app.dashed"
        case .scheduleStarted: return "moon.stars.fill"
        case .scheduleEnded: return "sun.max.fill"
        case .authorizationChanged: return "key.fill"
        case .pinChallenge: return "lock.shield.fill"
        case .shieldInteraction: return "exclamationmark.shield.fill"
        }
    }
}

public struct ActivityEventRecord: Codable, Sendable, Identifiable, Hashable {
    public let id: UUID
    public let timestamp: Date
    public let kind: ActivityEventKind
    public let title: String
    public let detail: String
    public let source: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        kind: ActivityEventKind,
        title: String,
        detail: String,
        source: String = "App"
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.title = title
        self.detail = detail
        self.source = source
    }
}

public struct StreakMetrics: Codable, Sendable, Equatable {
    public var streakStartDate: Date
    public var longestStreakDays: Int
    public var currentDays: Int
    public var currentRemainderHours: Int

    public init(
        streakStartDate: Date = Date(),
        longestStreakDays: Int = 0,
        currentDays: Int = 0,
        currentRemainderHours: Int = 0
    ) {
        self.streakStartDate = streakStartDate
        self.longestStreakDays = longestStreakDays
        self.currentDays = currentDays
        self.currentRemainderHours = currentRemainderHours
    }
}

public enum UpstreamDnsOption: String, Codable, Sendable, CaseIterable, Identifiable {
    case cloudflareFamily = "Cloudflare Family"
    case cleanBrowsingAdult = "CleanBrowsing Adult"
    case adGuardFamily = "AdGuard Family"

    public var id: String { rawValue }

    public var dohURLString: String {
        switch self {
        case .cloudflareFamily:
            return "https://family.cloudflare-dns.com/dns-query"
        case .cleanBrowsingAdult:
            return "https://doh.cleanbrowsing.org/doh/adult-filter/"
        case .adGuardFamily:
            return "https://family.adguard-dns.com/dns-query"
        }
    }

    public var serverAddresses: [String] {
        switch self {
        case .cloudflareFamily:
            return ["1.1.1.3", "1.0.0.3"]
        case .cleanBrowsingAdult:
            return ["185.228.168.168", "185.228.169.168"]
        case .adGuardFamily:
            return ["94.140.14.15", "94.140.15.16"]
        }
    }
}

public enum AppearancePreference: String, Codable, Sendable, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    public var id: String { rawValue }
}

public struct CooldownStatus: Sendable, Equatable {
    public let isActive: Bool
    public let remainingSeconds: Int
    public let isReadyToDeactivate: Bool

    public var formattedCountdown: String {
        StrictLockPolicy.formatCountdown(seconds: remainingSeconds)
    }
}

public enum MainTab: String, CaseIterable, Identifiable, Sendable {
    case home = "Home"
    case protection = "Protection"
    case blocklists = "Blocklists"
    case activity = "Activity"
    case settings = "Settings"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .home: return "shield.lefthalf.filled"
        case .protection: return "slider.horizontal.3"
        case .blocklists: return "list.bullet.rectangle.portrait"
        case .activity: return "waveform.path.ecg"
        case .settings: return "gearshape"
        }
    }
}
