import Foundation
import NetworkExtension

@MainActor
@Observable
final class NetworkFilterService {
    private(set) var capabilityState: NetworkFilterCapabilityState = .inactive
    private(set) var statusDetail: String = "System DNS / Packet Tunnel not configured."
    private(set) var isBusy: Bool = false

    private static let tunnelBundleIdentifier = "com.safenet.ios.tunnel"

    func refreshStatus() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            if let manager = managers.first(where: {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.tunnelBundleIdentifier
            }) {
                let status = manager.connection.status
                switch status {
                case .connected, .connecting, .reasserting:
                    capabilityState = .active
                    statusDetail = "Packet Tunnel active (\(manager.localizedDescription ?? "SafeNet DNS"))."
                case .disconnected, .disconnecting, .invalid:
                    capabilityState = manager.isEnabled ? .inactive : .inactive
                    statusDetail = manager.isEnabled
                        ? "VPN configuration installed (currently disconnected)."
                        : "VPN configuration disabled in iOS Settings."
                @unknown default:
                    capabilityState = .inactive
                    statusDetail = "Unknown tunnel state."
                }
            } else {
                capabilityState = .inactive
                statusDetail = "Optional local DNS tunnel not yet added."
            }
        } catch {
            applyNetworkExtensionError(error)
        }
    }

    func enablePacketTunnel(upstream: UpstreamDnsOption) async {
        isBusy = true
        defer { isBusy = false }

        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            let manager = managers.first(where: {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.tunnelBundleIdentifier
            }) ?? NETunnelProviderManager()

            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.tunnelBundleIdentifier
            proto.serverAddress = upstream.serverAddresses.first ?? "1.1.1.3"
            proto.providerConfiguration = [
                "upstreamProvider": upstream.rawValue,
                "dohURL": upstream.dohURLString
            ]

            manager.protocolConfiguration = proto
            manager.localizedDescription = "SafeNet DNS Filter"
            manager.isEnabled = true

            try await manager.saveToPreferences()
            try await manager.loadFromPreferences()
            try manager.connection.startVPNTunnel()

            await refreshStatus()
        } catch {
            applyNetworkExtensionError(error)
        }
    }

    func disablePacketTunnel() async {
        isBusy = true
        defer { isBusy = false }

        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            for manager in managers where
                (manager.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.tunnelBundleIdentifier {
                manager.connection.stopVPNTunnel()
                manager.isEnabled = false
                try await manager.saveToPreferences()
            }
            await refreshStatus()
        } catch {
            applyNetworkExtensionError(error)
        }
    }

    func configureEncryptedDnsProfile(upstream: UpstreamDnsOption) async -> Bool {
        let dnsManager = NEDNSSettingsManager.shared()
        do {
            try await dnsManager.loadFromPreferences()
            let settings = NEDNSOverHTTPSSettings(servers: upstream.serverAddresses)
            settings.serverURL = URL(string: upstream.dohURLString)
            dnsManager.dnsSettings = settings
            dnsManager.localizedDescription = "SafeNet \(upstream.rawValue)"
            try await dnsManager.saveToPreferences()
            statusDetail = "Encrypted DNS profile saved. Enable it under Settings > General > VPN & Device Management > DNS."
            return true
        } catch {
            applyNetworkExtensionError(error)
            return false
        }
    }

    private func applyNetworkExtensionError(_ error: Error) {
        let nsError = error as NSError
        let msg = nsError.localizedDescription
        if msg.localizedCaseInsensitiveContains("entitlement") ||
            msg.localizedCaseInsensitiveContains("permission") ||
            nsError.code == NEVPNError.configurationReadWriteFailed.rawValue {
            capabilityState = .requiresEntitlement
            statusDetail = "NetworkExtension requires an Apple-approved Packet Tunnel / DNS provisioning profile (\(msg))."
        } else if nsError.code == NEVPNError.configurationDisabled.rawValue {
            capabilityState = .permissionDenied
            statusDetail = "Configuration disabled by system or user."
        } else {
            capabilityState = .requiresEntitlement
            statusDetail = msg
        }
    }
}
