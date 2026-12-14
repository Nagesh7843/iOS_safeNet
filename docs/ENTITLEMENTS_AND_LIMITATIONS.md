# SafeNet iOS — Apple Entitlements, Permissions & Platform Limitations

SafeNet iOS relies exclusively on documented Apple APIs and honestly reports capability availability in `EntitlementDiagnosticsSheet`. No feature fakes enforcement status when an authorization or entitlement is absent.

## 1. Required Entitlements & Provisioning

| Capability | Entitlement Key | Apple Approval Required | Purpose |
| :--- | :--- | :--- | :--- |
| **Family Controls** | `com.apple.developer.family-controls` | Development works with paid Apple Developer Program; Distribution requires Apple entitlement approval form | Authorizes `AuthorizationCenter.shared` (`.individual` and `.child`), `ManagedSettingsStore`, `FamilyActivityPicker`, and `DeviceActivityCenter` |
| **App Groups** | `com.apple.security.application-groups` (`group.com.safenet.ios`) | Standard Developer Program | Synchronizes custom rules, strict-lock flags, schedules, and extension event logs between app and extensions |
| **Keychain Sharing** | `keychain-access-groups` | Standard Developer Program | Stores salted SHA-256 PIN digests and 10-minute cooldown timestamps cleanly |
| **Network Extension** *(Optional)* | `com.apple.developer.networking.networkextension` (`packet-tunnel-provider`, `dns-proxy`) | **Requires explicit Apple entitlement request approval** | Enables `SafeNetPacketTunnel` local DNS inspection and `NEDNSSettingsManager` configuration |

## 2. Genuine Platform Limitations Enforced by iOS

1. **ManagedSettings 50-Domain Web Filter Cap**:
   - `ManagedSettingsStore.webContent.blockedByFilter = .auto(blocked, except: allowed)` accepts at most **50** explicit `WebDomain` entries in `blocked` and **50** in `except`.
   - `DomainPolicyEngine.managedSettingsWebDomainStrings()` automatically prioritizes user-added custom domains before built-in baseline rules while still enabling Apple's built-in adult-content `AutoFilter`.
2. **iOS App Store & Sandboxing Boundaries**:
   - Third-party iOS apps cannot inspect keystrokes or accessibility UI trees across Safari or third-party apps (unlike Android's `AccessibilityService`). SafeNet does **not** fake keyword/accessibility scraping on iOS; web filtering uses `ManagedSettings` + `ShieldConfiguration`/`ShieldAction` + optional `NetworkExtension`.
   - Without `FamilyControls` entitlement approval or on the iOS Simulator (where the Screen Time daemon may reject `.requestAuthorization`), `FamilyControlsService` catches the error and marks state as `Requires Entitlement` / `Setup Required` rather than pretending protection is active.
   - Without Apple's `NetworkExtension` approval, `NetworkFilterService` catches provisioning errors and shows `Requires Apple NE Entitlement` rather than reporting a fake active VPN.
3. **Anti-Uninstall Guard (`denyAppRemoval`)**:
   - Enforced via `ManagedSettingsStore.application.denyAppRemoval = true` once Family Controls is authorized, subject to Apple's Screen Time system behavior (on individual vs supervised/child accounts).
