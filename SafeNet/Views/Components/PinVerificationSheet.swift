import SwiftUI

struct PinVerificationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    let coordinator: AppCoordinator
    let action: AppCoordinator.SecurityChallengeAction

    @State private var pinInput: String = ""
    @State private var confirmPinInput: String = ""
    @State private var currentPinInput: String = ""
    @State private var errorMessage: String?
    @State private var isPinVerified: Bool = false

    private var isCreatingNewPin: Bool {
        !coordinator.pinService.isPinConfigured || (action == .manageSecurityPin && isPinVerified)
    }

    private var requiresCooldown: Bool {
        action == .deactivateProtection &&
        (coordinator.groupStore.isStrictLockEnabled || coordinator.pinService.isPinConfigured)
    }

    var body: some View {
        LiquidGlassSheet(
            title: sheetTitle,
            subtitle: sheetSubtitle
        ) {
            VStack(spacing: 16) {
                if action == .manageSecurityPin {
                    pinManagementBody
                } else if !coordinator.pinService.isPinConfigured {
                    firstTimePinSetupBody
                } else if !isPinVerified {
                    pinChallengeBody
                } else if requiresCooldown {
                    cooldownGateBody
                }
            }
        }
    }

    private var sheetTitle: String {
        switch action {
        case .deactivateProtection: return "Authorize Deactivation"
        case .disableStrictLock: return "Disable Strict Lock"
        case .resetCleanStreak: return "Reset Clean Streak"
        case .manageSecurityPin: return coordinator.pinService.isPinConfigured ? "Update Security PIN" : "Create Security PIN"
        }
    }

    private var sheetSubtitle: String? {
        switch action {
        case .deactivateProtection:
            return "Security verification prevents impulsive disabling of SafeNet protection."
        case .disableStrictLock:
            return "Enter your PIN to unlock Strict Lock settings."
        case .resetCleanStreak:
            return "Confirm your PIN before resetting your Clean Streak counter."
        case .manageSecurityPin:
            return "Your PIN is hashed with SHA-256 and stored in the iOS Keychain."
        }
    }

    @ViewBuilder
    private var pinChallengeBody: some View {
        LiquidGlassCard {
            VStack(spacing: 14) {
                SecureField("Enter 4–8 digit PIN", text: $pinInput)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                    .accessibilityIdentifier("pin_entry_field")

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                LiquidGlassButton("Verify PIN", systemImage: "lock.open.fill") {
                    verifySubmittedPin()
                }

                if coordinator.groupStore.biometricUnlockEnabled && coordinator.pinService.canUseBiometrics {
                    LiquidGlassButton("Verify with Face ID", systemImage: "faceid", kind: .secondary) {
                        Task {
                            let ok = await coordinator.pinService.authenticateWithBiometrics(
                                reason: "Verify identity to authorize SafeNet changes."
                            )
                            if ok {
                                onPinVerified()
                            } else {
                                errorMessage = "Biometric verification did not succeed."
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var cooldownGateBody: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let status = coordinator.pinService.currentCooldownStatus(now: context.date)

            LiquidGlassCard {
                VStack(spacing: 16) {
                    if status.isReadyToDeactivate {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(LiquidGlassTheme.successAccent(for: colorScheme))

                        Text("Ready Window Open")
                            .font(.headline)

                        Text("The 10-minute cooldown is complete. Confirm within 2 minutes to deactivate protection.")
                            .font(.subheadline)
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            .multilineTextAlignment(.center)

                        LiquidGlassButton("Confirm Deactivation", systemImage: "shield.slash.fill", kind: .destructive) {
                            coordinator.executeAuthorizedAction(.deactivateProtection)
                        }
                    } else if status.isActive {
                        Text(status.formattedCountdown)
                            .font(.system(size: 44, weight: .bold, design: .monospaced))
                            .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))

                        Text("10-Minute Protection Cooldown Active")
                            .font(.headline)

                        Text("Protection remains enforced until this timer reaches 00:00.")
                            .font(.subheadline)
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            .multilineTextAlignment(.center)

                        LiquidGlassButton("Keep Protection Active", systemImage: "checkmark.shield.fill", kind: .primary) {
                            try? coordinator.pinService.resetCooldown()
                            NotificationService.shared.cancelCooldownNotification()
                            dismiss()
                        }
                    } else {
                        Image(systemName: "timer")
                            .font(.system(size: 38))
                            .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))

                        Text("Start 10-Minute Cooldown")
                            .font(.headline)

                        Text("Deactivating protection requires waiting 10 minutes before final confirmation.")
                            .font(.subheadline)
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            .multilineTextAlignment(.center)

                        LiquidGlassButton("Start 10-Minute Timer", systemImage: "hourglass.badge.plus") {
                            do {
                                try coordinator.pinService.beginDeactivationCooldown()
                                Task {
                                    await NotificationService.shared.scheduleCooldownReadyNotification(
                                        afterSeconds: StrictLockPolicy.deactivationCooldownSeconds
                                    )
                                }
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var firstTimePinSetupBody: some View {
        LiquidGlassCard {
            VStack(spacing: 14) {
                Text("No Security PIN is configured yet. Create one to guard settings, or continue if no PIN lock is set.")
                    .font(.subheadline)
                    .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))

                SecureField("New PIN (4–8 digits)", text: $pinInput)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                SecureField("Confirm PIN", text: $confirmPinInput)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                }

                LiquidGlassButton("Save PIN & Continue", systemImage: "checkmark.shield.fill") {
                    guard saveNewPin() else { return }
                    onPinVerified()
                }

                if action != .manageSecurityPin {
                    LiquidGlassButton("Proceed Without PIN", kind: .secondary) {
                        isPinVerified = true
                        if !requiresCooldown {
                            coordinator.executeAuthorizedAction(action)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var pinManagementBody: some View {
        if coordinator.pinService.isPinConfigured && !isPinVerified {
            LiquidGlassCard {
                VStack(spacing: 14) {
                    SecureField("Current PIN", text: $currentPinInput)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                    }

                    LiquidGlassButton("Verify Current PIN", systemImage: "key.fill") {
                        if coordinator.pinService.verifyPin(currentPinInput) {
                            errorMessage = nil
                            isPinVerified = true
                        } else {
                            errorMessage = "Incorrect current PIN."
                        }
                    }

                    LiquidGlassButton("Remove PIN Lock", kind: .destructive) {
                        if coordinator.pinService.verifyPin(currentPinInput) {
                            try? coordinator.pinService.clearPin()
                            coordinator.recordActivity(
                                kind: .pinChallenge,
                                title: "Security PIN Removed",
                                detail: "PIN lock cleared from Keychain."
                            )
                            dismiss()
                        } else {
                            errorMessage = "Enter current PIN before removing PIN lock."
                        }
                    }
                }
            }
        } else {
            LiquidGlassCard {
                VStack(spacing: 14) {
                    SecureField("New PIN (4–8 digits)", text: $pinInput)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                    SecureField("Confirm PIN", text: $confirmPinInput)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                    }

                    LiquidGlassButton("Save Security PIN", systemImage: "lock.fill") {
                        if saveNewPin() {
                            coordinator.recordActivity(
                                kind: .pinChallenge,
                                title: "Security PIN Saved",
                                detail: "Salted SHA-256 PIN digest stored in iOS Keychain."
                            )
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private func verifySubmittedPin() {
        guard coordinator.pinService.verifyPin(pinInput) else {
            errorMessage = "Incorrect PIN. Try again."
            return
        }
        errorMessage = nil
        onPinVerified()
    }

    private func onPinVerified() {
        isPinVerified = true
        if !requiresCooldown && action != .manageSecurityPin {
            coordinator.executeAuthorizedAction(action)
        }
    }

    @discardableResult
    private func saveNewPin() -> Bool {
        errorMessage = nil
        guard SecurityPinService.isValidPin(pinInput) else {
            errorMessage = "PIN must be 4 to 8 digits."
            return false
        }
        guard pinInput == confirmPinInput else {
            errorMessage = "PIN confirmation does not match."
            return false
        }
        do {
            try coordinator.pinService.configurePin(pinInput)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
