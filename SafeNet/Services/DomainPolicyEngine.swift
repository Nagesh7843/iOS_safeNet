import Foundation

// MARK: - Domain Normalization & Evaluation Engine

public struct DomainPolicyEngine: Sendable {
    public static let maxManagedSettingsWebDomains = 50

    public static let defaultAllowlistDomains: [String] = [
        "wikipedia.org",
        "khanacademy.org",
        "nih.gov",
        "cdc.gov",
        "apple.com"
    ]

    public static let defaultAdultBaselineDomains: [String] = [
        "pornhub.com",
        "xvideos.com",
        "xnxx.com",
        "redtube.com",
        "youporn.com",
        "xhamster.com",
        "onlyfans.com",
        "chaturbate.com",
        "stripchat.com",
        "bongacams.com",
        "livejasmin.com",
        "brazzers.com"
    ]

    public static let defaultMalwareBaselineDomains: [String] = [
        "testsafebrowsing.appspot.com",
        "malware.testing.google.test"
    ]

    public static let defaultGamblingBaselineDomains: [String] = [
        "bet365.com",
        "draftkings.com",
        "fanduel.com",
        "pokerstars.com"
    ]

    public var blockedRules: [DomainRule]
    public var allowlistDomains: Set<String>
    public var enabledCategories: Set<BlockCategory>

    public init(
        blockedRules: [DomainRule] = DomainPolicyEngine.seedDefaultRules(),
        allowlistDomains: Set<String> = Set(DomainPolicyEngine.defaultAllowlistDomains),
        enabledCategories: Set<BlockCategory> = Set(BlockCategory.allCases.filter(\.defaultEnabled))
    ) {
        self.blockedRules = blockedRules
        self.allowlistDomains = Set(allowlistDomains.map(Self.normalizeDomain).filter { !$0.isEmpty })
        self.enabledCategories = enabledCategories
    }

    public static func seedDefaultRules() -> [DomainRule] {
        let adult = defaultAdultBaselineDomains.map {
            DomainRule(domain: $0, category: .adult, isEnabled: true, isBuiltIn: true)
        }
        let malware = defaultMalwareBaselineDomains.map {
            DomainRule(domain: $0, category: .malware, isEnabled: true, isBuiltIn: true)
        }
        let gambling = defaultGamblingBaselineDomains.map {
            DomainRule(domain: $0, category: .gambling, isEnabled: true, isBuiltIn: true)
        }
        return adult + malware + gambling
    }

    /// Normalizes raw URLs, hostnames, schemes, ports, paths, and trailing dots into a canonical lowercase host.
    public static func normalizeDomain(_ raw: String) -> String {
        var value = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if value.isEmpty { return "" }

        if let schemeRange = value.range(of: "://") {
            value = String(value[schemeRange.upperBound...])
        }
        if let slashIndex = value.firstIndex(of: "/") {
            value = String(value[..<slashIndex])
        }
        if let queryIndex = value.firstIndex(of: "?") {
            value = String(value[..<queryIndex])
        }
        if let portIndex = value.firstIndex(of: ":") {
            value = String(value[..<portIndex])
        }
        while value.hasPrefix("www.") {
            value = String(value.dropFirst(4))
        }
        while value.hasSuffix(".") {
            value = String(value.dropLast())
        }
        return value
    }

    public static func isValidHost(_ raw: String) -> Bool {
        let normalized = normalizeDomain(raw)
        guard !normalized.isEmpty,
              normalized.count <= 253,
              normalized.contains("."),
              !normalized.contains(" "),
              !normalized.hasPrefix("."),
              !normalized.hasSuffix(".") else {
            return false
        }
        let labels = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2 else { return false }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-"))
        for label in labels {
            guard !label.isEmpty,
                  label.count <= 63,
                  !label.hasPrefix("-"),
                  !label.hasSuffix("-"),
                  label.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
                return false
            }
        }
        return true
    }

    public func isAllowlisted(_ domain: String) -> Bool {
        let normalized = Self.normalizeDomain(domain)
        guard !normalized.isEmpty else { return false }
        return Self.domainMatchesSet(normalized, candidates: allowlistDomains)
    }

    public func evaluate(_ domain: String) -> DomainEvaluationResult {
        let normalized = Self.normalizeDomain(domain)
        guard !normalized.isEmpty else {
            return DomainEvaluationResult(normalizedDomain: normalized, decision: .allow)
        }

        if isAllowlisted(normalized) {
            return DomainEvaluationResult(normalizedDomain: normalized, decision: .allow)
        }

        let activeRules = blockedRules.filter { $0.isEnabled && enabledCategories.contains($0.category) }
        for rule in activeRules where !rule.domain.isEmpty {
            if Self.domainMatches(normalized, ruleDomain: rule.domain) {
                return DomainEvaluationResult(
                    normalizedDomain: normalized,
                    decision: .block,
                    matchedCategory: rule.category,
                    matchedRule: rule.domain
                )
            }
        }

        return DomainEvaluationResult(normalizedDomain: normalized, decision: .allow)
    }

    /// Returns up to 50 prioritized blocked domains to fit Apple's `ManagedSettings.WebDomain` limit,
    /// keeping custom user-added rules prioritized before built-in baseline rules.
    public func managedSettingsWebDomainStrings() -> [String] {
        let activeCustom = blockedRules
            .filter { $0.isEnabled && !$0.isBuiltIn && enabledCategories.contains($0.category) }
            .map(\.domain)
        let activeBuiltIn = blockedRules
            .filter { $0.isEnabled && $0.isBuiltIn && enabledCategories.contains($0.category) }
            .map(\.domain)

        var seen = Set<String>()
        var result: [String] = []
        for domain in activeCustom + activeBuiltIn {
            guard !domain.isEmpty,
                  !isAllowlisted(domain),
                  !seen.contains(domain) else { continue }
            seen.insert(domain)
            result.append(domain)
            if result.count >= Self.maxManagedSettingsWebDomains {
                break
            }
        }
        return result
    }

    public func managedSettingsAllowedDomainStrings() -> [String] {
        Array(allowlistDomains.prefix(Self.maxManagedSettingsWebDomains))
    }

    private static func domainMatchesSet(_ normalizedHost: String, candidates: Set<String>) -> Bool {
        if candidates.contains(normalizedHost) {
            return true
        }
        let labels = normalizedHost.split(separator: ".")
        guard labels.count > 1 else { return false }
        for index in 1..<labels.count {
            let parent = labels[index...].joined(separator: ".")
            if candidates.contains(parent) {
                return true
            }
        }
        return false
    }

    private static func domainMatches(_ normalizedHost: String, ruleDomain: String) -> Bool {
        if normalizedHost == ruleDomain { return true }
        return normalizedHost.hasSuffix("." + ruleDomain)
    }
}

// MARK: - Strict Lock, Cooldown & Clean Streak Policy Math

public enum StrictLockPolicy: Sendable {
    public static let deactivationCooldownSeconds: Int = 600 // 10 minutes
    public static let deactivationReadyWindowSeconds: Int = 120 // 2 minutes once cooldown finishes

    public static func isWithinScheduleWindow(
        date: Date = Date(),
        schedule: SchedulePolicy,
        calendar: Calendar = .current
    ) -> Bool {
        guard schedule.isEnabled else { return false }
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let nowMinutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)
        let startMinutes = clampMinutes(hour: schedule.startHour, minute: schedule.startMinute)
        let endMinutes = clampMinutes(hour: schedule.endHour, minute: schedule.endMinute)

        if startMinutes == endMinutes {
            return true
        }
        if startMinutes < endMinutes {
            return nowMinutes >= startMinutes && nowMinutes < endMinutes
        } else {
            return nowMinutes >= startMinutes || nowMinutes < endMinutes
        }
    }

    public static func cooldownStatus(
        startedAt: Date?,
        now: Date = Date()
    ) -> CooldownStatus {
        guard let startedAt else {
            return CooldownStatus(
                isActive: false,
                remainingSeconds: deactivationCooldownSeconds,
                isReadyToDeactivate: false
            )
        }
        let elapsed = max(0, Int(now.timeIntervalSince(startedAt)))
        if elapsed < deactivationCooldownSeconds {
            return CooldownStatus(
                isActive: true,
                remainingSeconds: deactivationCooldownSeconds - elapsed,
                isReadyToDeactivate: false
            )
        }
        if elapsed <= deactivationCooldownSeconds + deactivationReadyWindowSeconds {
            return CooldownStatus(
                isActive: false,
                remainingSeconds: 0,
                isReadyToDeactivate: true
            )
        }
        return CooldownStatus(
            isActive: false,
            remainingSeconds: deactivationCooldownSeconds,
            isReadyToDeactivate: false
        )
    }

    public static func formatCountdown(seconds: Int) -> String {
        let clamped = max(0, seconds)
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    public static func calculateStreakMetrics(
        startDate: Date,
        previousLongestDays: Int,
        now: Date = Date()
    ) -> StreakMetrics {
        let totalHours = max(0, Int(now.timeIntervalSince(startDate) / 3600))
        let days = totalHours / 24
        let remainderHours = totalHours % 24
        return StreakMetrics(
            streakStartDate: startDate,
            longestStreakDays: max(previousLongestDays, days),
            currentDays: days,
            currentRemainderHours: remainderHours
        )
    }

    private static func clampMinutes(hour: Int, minute: Int) -> Int {
        let h = ((hour % 24) + 24) % 24
        let m = ((minute % 60) + 60) % 60
        return h * 60 + m
    }
}
