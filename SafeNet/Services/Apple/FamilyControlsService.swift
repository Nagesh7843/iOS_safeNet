import Combine
import FamilyControls
import Foundation

@MainActor
@Observable
final class FamilyControlsService {
    private(set) var authState: FamilyControlsAuthState = .notDetermined
    private(set) var lastErrorMessage: String?

    private var cancellable: AnyCancellable?

    init() {
        refreshStatus()
        cancellable = AuthorizationCenter.shared.$authorizationStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.authState = Self.mapStatus(status)
            }
    }

    func refreshStatus() {
        authState = Self.mapStatus(AuthorizationCenter.shared.authorizationStatus)
    }

    @discardableResult
    func requestAuthorization(for member: FamilyControlsMember = .individual) async -> FamilyControlsAuthState {
        lastErrorMessage = nil
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: member)
            refreshStatus()
            return authState
        } catch {
            let nsError = error as NSError
            lastErrorMessage = nsError.localizedDescription
            if nsError.domain == "FamilyControls.FamilyControlsError" && nsError.code == 0 {
                // Restricted / entitlement missing or simulator without Screen Time daemon
                authState = .unavailable
            } else {
                refreshStatus()
                if authState == .notDetermined {
                    authState = .unavailable
                }
            }
            return authState
        }
    }

    func revokeAuthorization() async {
        await withCheckedContinuation { continuation in
            AuthorizationCenter.shared.revokeAuthorization { [weak self] _ in
                Task { @MainActor in
                    self?.refreshStatus()
                    continuation.resume()
                }
            }
        }
    }

    private static func mapStatus(_ status: AuthorizationStatus) -> FamilyControlsAuthState {
        switch status {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .approved:
            return .approved
        @unknown default:
            return .notDetermined
        }
    }
}
