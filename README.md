# SafeNet iOS (Swift 6 / SwiftUI)

Native iOS implementation of SafeNet featuring an Apple **Liquid Glass** interface, Apple **Screen Time (`FamilyControls`, `ManagedSettings`, `DeviceActivity`)**, optional **NetworkExtension DNS filtering**, Keychain-backed **Security PIN + 10-minute cooldown**, and **SwiftData** logging.

## Quick Start for macOS / Xcode

```bash
git clone https://github.com/Nagesh7843/iOS_safeNet.git
cd iOS_safeNet
open SafeNet.xcodeproj
```

1. Select the **`SafeNet`** scheme in Xcode 16+ (Swift 6, iOS 17.0+).
2. In **Signing & Capabilities** for `SafeNet` and extension targets (`SafeNetMonitorExtension`, `SafeNetShieldConfiguration`, `SafeNetShieldAction`, `SafeNetPacketTunnel`), assign your Apple Developer **Team** and update bundle prefixes (`com.safenet.ios*`) and App Group (`group.com.safenet.ios`) if needed.
3. Run unit tests (`SafeNetTests`) via **`Cmd + U`** or pure Swift domain tests via `swift test`.

See [docs/SETUP_AND_XCODE_GUIDE.md](docs/SETUP_AND_XCODE_GUIDE.md) and [docs/ENTITLEMENTS_AND_LIMITATIONS.md](docs/ENTITLEMENTS_AND_LIMITATIONS.md) for Apple entitlement details (including optional `NetworkExtension` build notes).
