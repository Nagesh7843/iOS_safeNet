import CryptoKit
import Foundation
import LocalAuthentication
import Security

public enum SecurityPinError: Error, LocalizedError, Sendable {
    case invalidPinFormat
    case persistenceFailure(String)

    public var errorDescription: String? {
        switch self {
        case .invalidPinFormat:
            return "Security PIN must be 4 to 8 numeric digits."
        case .persistenceFailure(let detail):
            return detail
        }
    }
}

public protocol BiometricAuthenticating: Sendable {
    func canEvaluateBiometrics() -> Bool
    func authenticate(reason: String) async -> Bool
}

public final class SystemBiometricAuthenticator: BiometricAuthenticating, @unchecked Sendable {
    public init() {}

    public func canEvaluateBiometrics() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    public func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use PIN"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
        } catch {
            return false
        }
    }
}

public final class SecurityPinService: @unchecked Sendable {
    private enum Keys {
        static let pinDigest = "safenet.security.pin.digest"
        static let pinSalt = "safenet.security.pin.salt"
        static let cooldownStartedAt = "safenet.security.cooldown.startedAt"
    }

    private let keychain: KeychainStorageProtocol
    private let biometrics: BiometricAuthenticating

    public init(
        keychain: KeychainStorageProtocol = KeychainService(),
        biometrics: BiometricAuthenticating = SystemBiometricAuthenticator()
    ) {
        self.keychain = keychain
        self.biometrics = biometrics
    }

    public var isPinConfigured: Bool {
        keychain.data(forKey: Keys.pinDigest) != nil && keychain.data(forKey: Keys.pinSalt) != nil
    }

    public var canUseBiometrics: Bool {
        biometrics.canEvaluateBiometrics()
    }

    public func configurePin(_ pin: String) throws {
        guard Self.isValidPin(pin) else {
            throw SecurityPinError.invalidPinFormat
        }
        let salt = try Self.generateSalt()
        let digest = Self.hashPin(pin, salt: salt)
        do {
            try keychain.setData(salt, forKey: Keys.pinSalt)
            try keychain.setData(digest, forKey: Keys.pinDigest)
        } catch {
            throw SecurityPinError.persistenceFailure(error.localizedDescription)
        }
    }

    public func verifyPin(_ pin: String) -> Bool {
        guard let salt = keychain.data(forKey: Keys.pinSalt),
              let expectedDigest = keychain.data(forKey: Keys.pinDigest) else {
            return false
        }
        let candidateDigest = Self.hashPin(pin, salt: salt)
        return Self.constantTimeEquals(candidateDigest, expectedDigest)
    }

    public func clearPin() throws {
        try keychain.deleteValue(forKey: Keys.pinDigest)
        try keychain.deleteValue(forKey: Keys.pinSalt)
        try resetCooldown()
    }

    public func authenticateWithBiometrics(reason: String) async -> Bool {
        await biometrics.authenticate(reason: reason)
    }

    // MARK: - 10-Minute Deactivation Cooldown Gate

    public func beginDeactivationCooldown(at date: Date = Date()) throws {
        var timestamp = date.timeIntervalSince1970
        let data = Data(bytes: &timestamp, count: MemoryLayout<TimeInterval>.size)
        try keychain.setData(data, forKey: Keys.cooldownStartedAt)
    }

    public func cooldownStartDate() -> Date? {
        guard let data = keychain.data(forKey: Keys.cooldownStartedAt),
              data.count == MemoryLayout<TimeInterval>.size else {
            return nil
        }
        let interval = data.withUnsafeBytes { $0.load(as: TimeInterval.self) }
        guard interval > 0 else { return nil }
        return Date(timeIntervalSince1970: interval)
    }

    public func currentCooldownStatus(now: Date = Date()) -> CooldownStatus {
        StrictLockPolicy.cooldownStatus(startedAt: cooldownStartDate(), now: now)
    }

    public func resetCooldown() throws {
        try keychain.deleteValue(forKey: Keys.cooldownStartedAt)
    }

    public static func isValidPin(_ pin: String) -> Bool {
        let trimmed = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 4 && trimmed.count <= 8 else { return false }
        return trimmed.allSatisfy(\.isNumber)
    }

    private static func generateSalt() throws -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        guard status == errSecSuccess else {
            throw SecurityPinError.persistenceFailure("Unable to generate cryptographic salt.")
        }
        return Data(bytes)
    }

    private static func hashPin(_ pin: String, salt: Data) -> Data {
        var combined = Data()
        combined.append(salt)
        combined.append(Data(pin.utf8))
        // Strengthen digest across 10,000 SHA-256 rounds
        var hash = Data(SHA256.hash(data: combined))
        for _ in 0..<10_000 {
            var iterInput = Data(hash)
            iterInput.append(salt)
            hash = Data(SHA256.hash(data: iterInput))
        }
        return hash
    }

    private static func constantTimeEquals(_ lhs: Data, _ rhs: Data) -> Bool {
        guard lhs.count == rhs.count else { return false }
        var diff: UInt8 = 0
        for (a, b) in zip(lhs, rhs) {
            diff |= (a ^ b)
        }
        return diff == 0
    }
}
