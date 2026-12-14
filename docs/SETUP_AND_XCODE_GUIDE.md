# SafeNet iOS — Xcode Setup & Build Guide

## Prerequisites

- **macOS 15+** with **Xcode 16+** (Swift 6.0 compiler & iOS 17.0+ SDK).
- **Apple Developer Account** (Paid Apple Developer membership is required to enable the `Family Controls` capability on physical devices; `NetworkExtension` Packet Tunnel additionally requires Apple's Network Extension entitlement approval).
- **Physical iPhone / iPad** recommended for `FamilyControls`, `ManagedSettings`, `DeviceActivity`, and `NetworkExtension` testing. Pure domain logic unit tests (`DomainPolicyEngineTests`, `StrictLockAndCooldownTests`, `KeychainAndPinServiceTests`, `StreakTrackerTests`, `ManagedSettingsSyncTests`) also run in iOS Simulator.

## 1. Opening in Xcode

```bash
cd ios
open SafeNet.xcodeproj
```

1. Select the **`SafeNet`** scheme.
2. In **Signing & Capabilities** for all targets (`SafeNet`, `SafeNetMonitorExtension`, `SafeNetShieldConfiguration`, `SafeNetShieldAction`, `SafeNetPacketTunnel`), select your Apple Developer **Team** and update bundle identifiers (`com.safenet.ios*`) + App Group (`group.com.safenet.ios`) if your team requires unique reverse-DNS prefixes.
3. **Note if building without NetworkExtension approval**: Temporarily remove `com.apple.developer.networking.networkextension` from `SafeNet/SafeNet.entitlements` and uncheck `SafeNetPacketTunnel` in `SafeNet` -> **Embed App Extensions** until Apple grants your NE entitlement. The rest of the app (Screen Time web filtering, app shields, schedules, Keychain PIN, cooldown, SwiftData logs, Liquid Glass UI) compiles and runs independently.

## 2. Running Tests

### Via Xcode
- Press **`Cmd + U`** on the `SafeNet` scheme to run `SafeNetTests` and `SafeNetUITests`.

### Via CLI (`xcodebuild` on macOS)
```bash
xcodebuild test \
  -project ios/SafeNet.xcodeproj \
  -scheme SafeNet \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### Pure Swift 6 Domain Tests (`Package.swift`)
```bash
cd ios
swift test
```

## 3. Keeping Android Independent

- All iOS sources live strictly inside `ios/`.
- Android Gradle (`build.gradle.kts`, `settings.gradle.kts`, `app/`) and Android Kotlin sources are completely untouched.
