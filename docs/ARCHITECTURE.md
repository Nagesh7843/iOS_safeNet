# SafeNet iOS — Architecture Overview

SafeNet iOS is an independent native **Swift 6 / SwiftUI** application built around Apple's Screen Time, Security, SwiftData, and NetworkExtension frameworks. It shares **zero** code, dependencies, or build configuration with the Android project at the repository root.

## 1. Targets (`SafeNet.xcodeproj`)

| Target | Bundle Identifier | Role |
| :--- | :--- | :--- |
| `SafeNet` | `com.safenet.ios` | Primary SwiftUI app with Apple Liquid Glass UI, MVVM ViewModels, SwiftData store, Keychain/PIN, and Apple framework coordinators |
| `SafeNetMonitorExtension` | `com.safenet.ios.monitor` | `DeviceActivityMonitor` subclass applying `ManagedSettingsStore` restrictions on scheduled risk intervals |
| `SafeNetShieldConfiguration` | `com.safenet.ios.shield-config` | `ShieldConfigurationDataSource` customizing the blocked app/domain overlay using frosted `.systemUltraThinMaterial` chrome |
| `SafeNetShieldAction` | `com.safenet.ios.shield-action` | `ShieldActionDelegate` handling shield button taps and recording events into `AppGroupStore` |
| `SafeNetPacketTunnel` | `com.safenet.ios.tunnel` | Optional `NEPacketTunnelProvider` inspecting UDP port-53 DNS requests against `DomainPolicyEngine` when Apple NE entitlement is provisioned |
| `SafeNetTests` | `com.safenet.ios.tests` | Swift unit test suite (`DomainPolicyEngine`, `StrictLockPolicy`, `SecurityPinService`, `StreakTracker`, `AppGroupStore`) |
| `SafeNetUITests` | `com.safenet.ios.uitests` | `XCUITest` suite validating tab bar navigation and protection action controls |

## 2. Layer Separation

- **Models (`SafeNet/Models/`)**: Pure `Sendable` domain structs (`DomainModels.swift`) and `@Model` SwiftData entities (`PersistenceModels.swift`).
- **Design System (`SafeNet/DesignSystem/`)**: Adaptive Light/Dark `LiquidGlassTheme` and reusable components (`LiquidGlassCard`, `LiquidGlassButton`, `LiquidGlassTabBar`, `LiquidGlassSheet`, `ProtectionStatusView`, `ShieldAnimation`, `GlassSettingsRow`).
- **Services (`SafeNet/Services/`)**:
  - `DomainPolicyEngine.swift` & `StrictLockPolicy`: Pure Swift 6 domain normalization, allowlist precedence, 50-domain `ManagedSettings` exporter, schedule windows, 10-minute cooldown math.
  - `Security/`: Hardware-backed Keychain storage (`KeychainService`), CryptoKit 10,000-round salted SHA-256 PIN verification (`SecurityPinService`), Face ID / Touch ID (`LocalAuthentication`).
  - `Apple/`: Genuine `FamilyControlsService`, `ManagedSettingsService`, `DeviceActivityService`, `NetworkFilterService`, `NotificationService`.
  - `Persistence/`: Thread-safe `AppGroupStore` (`group.com.safenet.ios`) and `StreakTracker`.
- **ViewModels (`SafeNet/ViewModels/`)**: `@MainActor @Observable` coordinator & feature ViewModels updating honestly on `scenePhase == .active`.
- **Views (`SafeNet/Views/`)**: Five screens (`DashboardView`, `ProtectionView`, `BlocklistsView`, `ActivityView`, `SettingsView`) plus modal sheets (`PinVerificationSheet`, `EntitlementDiagnosticsSheet`).
