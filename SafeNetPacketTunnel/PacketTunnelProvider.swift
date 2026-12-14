import Foundation
import NetworkExtension

@objc(SafeNetPacketTunnelProvider)
final class SafeNetPacketTunnelProvider: NEPacketTunnelProvider {
    private let groupStore = AppGroupStore()
    private var policyEngine = DomainPolicyEngine()
    private var isTunnelActive = false

    override func startTunnel(
        options: [String: NSObject]?,
        completionHandler: @escaping (Error?) -> Void
    ) {
        reloadPolicyFromAppGroup()

        let upstream = groupStore.upstreamDnsOption
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")

        let ipv4 = NEIPv4Settings(addresses: ["10.200.200.1"], subnetMasks: ["255.255.255.0"])
        ipv4.includedRoutes = [
            NEIPv4Route(destinationAddress: "10.200.200.2", subnetMask: "255.255.255.255")
        ]
        settings.ipv4Settings = ipv4

        let dns = NEDNSSettings(servers: ["10.200.200.2"] + upstream.serverAddresses)
        dns.matchDomains = [""]
        settings.dnsSettings = dns
        settings.mtu = 1400

        setTunnelNetworkSettings(settings) { [weak self] error in
            if let error {
                completionHandler(error)
                return
            }
            self?.isTunnelActive = true
            self?.groupStore.appendExtensionEvent(
                ActivityEventRecord(
                    kind: .protectionActivated,
                    title: "DNS Tunnel Started",
                    detail: "Local PacketTunnel DNS interceptor initialized with \(upstream.rawValue).",
                    source: "PacketTunnelExtension"
                )
            )
            self?.readDnsPackets()
            completionHandler(nil)
        }
    }

    override func stopTunnel(
        with reason: NEProviderStopReason,
        completionHandler: @escaping () -> Void
    ) {
        isTunnelActive = false
        groupStore.appendExtensionEvent(
            ActivityEventRecord(
                kind: .protectionDeactivated,
                title: "DNS Tunnel Stopped",
                detail: "PacketTunnel stopped (reason code: \(reason.rawValue)).",
                source: "PacketTunnelExtension"
            )
        )
        completionHandler()
    }

    private func reloadPolicyFromAppGroup() {
        let customBlocked = groupStore.customBlockedDomains.map {
            DomainRule(domain: $0, category: .adult, isEnabled: true, isBuiltIn: false)
        }
        let baseline = DomainPolicyEngine.seedDefaultRules()
        policyEngine = DomainPolicyEngine(
            blockedRules: customBlocked + baseline,
            allowlistDomains: Set(groupStore.allowlistedDomains),
            enabledCategories: groupStore.enabledCategories
        )
    }

    private func readDnsPackets() {
        packetFlow.readPackets { [weak self] packets, protocols in
            guard let self, self.isTunnelActive else { return }
            self.reloadPolicyFromAppGroup()

            for (packet, proto) in zip(packets, protocols) {
                self.inspectIPv4DnsPacket(packet, protocolNumber: proto)
            }
            self.readDnsPackets()
        }
    }

    private func inspectIPv4DnsPacket(_ packet: Data, protocolNumber: NSNumber) {
        // Parse minimal IPv4 header + UDP port 53 payload to extract queried hostname
        guard packet.count >= 28 else { return }
        let version = packet[0] >> 4
        guard version == 4 else { return }
        let ipHeaderLen = Int(packet[0] & 0x0F) * 4
        let ipProto = packet[9]
        guard ipProto == 17, packet.count >= ipHeaderLen + 8 + 12 else { return }

        let dstPort = (UInt16(packet[ipHeaderLen + 2]) << 8) | UInt16(packet[ipHeaderLen + 3])
        guard dstPort == 53 else { return }

        let dnsOffset = ipHeaderLen + 8
        let dnsData = packet.subdata(in: dnsOffset..<packet.count)
        guard let queriedDomain = extractDnsQuestionName(from: dnsData) else { return }

        let result = policyEngine.evaluate(queriedDomain)
        if result.decision == .block {
            groupStore.appendExtensionEvent(
                ActivityEventRecord(
                    kind: .domainBlocked,
                    title: "Blocked \(result.normalizedDomain)",
                    detail: "Filtered by \(result.matchedCategory?.rawValue ?? "SafeNet Policy").",
                    source: "PacketTunnelExtension"
                )
            )
            if let nxResponse = buildNxDomainReply(forIPv4Packet: packet, ipHeaderLen: ipHeaderLen, dnsData: dnsData) {
                packetFlow.writePackets([nxResponse], withProtocols: [protocolNumber])
            }
        }
    }

    private func extractDnsQuestionName(from dns: Data) -> String? {
        guard dns.count > 12 else { return nil }
        var index = 12
        var labels: [String] = []
        while index < dns.count {
            let length = Int(dns[index])
            if length == 0 {
                return labels.joined(separator: ".")
            }
            index += 1
            guard index + length <= dns.count,
                  let label = String(data: dns.subdata(in: index..<(index + length)), encoding: .utf8) else {
                return nil
            }
            labels.append(label)
            index += length
        }
        return nil
    }

    private func buildNxDomainReply(forIPv4Packet packet: Data, ipHeaderLen: Int, dnsData: Data) -> Data? {
        guard dnsData.count >= 12 else { return nil }
        var responseDns = Data(dnsData)
        // Standard response, Recursion Available, RCODE=3 (NXDOMAIN)
        responseDns[2] = (responseDns[2] & 0x01) | 0x80
        responseDns[3] = 0x83
        responseDns[6] = 0; responseDns[7] = 0
        responseDns[8] = 0; responseDns[9] = 0
        responseDns[10] = 0; responseDns[11] = 0

        var reply = Data(packet.prefix(ipHeaderLen + 8))
        // Swap src and dst IPv4 addresses
        for i in 0..<4 {
            let srcByte = packet[12 + i]
            reply[12 + i] = packet[16 + i]
            reply[16 + i] = srcByte
        }
        // Swap UDP ports
        reply[ipHeaderLen] = packet[ipHeaderLen + 2]
        reply[ipHeaderLen + 1] = packet[ipHeaderLen + 3]
        reply[ipHeaderLen + 2] = packet[ipHeaderLen]
        reply[ipHeaderLen + 3] = packet[ipHeaderLen + 1]

        let totalUdpLen = UInt16(8 + responseDns.count)
        reply[ipHeaderLen + 4] = UInt8(totalUdpLen >> 8)
        reply[ipHeaderLen + 5] = UInt8(totalUdpLen & 0xFF)
        reply[ipHeaderLen + 6] = 0
        reply[ipHeaderLen + 7] = 0 // UDP checksum optional in IPv4

        let totalIpLen = UInt16(ipHeaderLen + Int(totalUdpLen))
        reply[2] = UInt8(totalIpLen >> 8)
        reply[3] = UInt8(totalIpLen & 0xFF)
        reply[10] = 0
        reply[11] = 0
        let ipChecksum = computeIPv4Checksum(reply.prefix(ipHeaderLen))
        reply[10] = UInt8(ipChecksum >> 8)
        reply[11] = UInt8(ipChecksum & 0xFF)

        reply.append(responseDns)
        return reply
    }

    private func computeIPv4Checksum(_ header: Data) -> UInt16 {
        var sum: UInt32 = 0
        var i = 0
        while i + 1 < header.count {
            let word = (UInt32(header[i]) << 8) | UInt32(header[i + 1])
            sum += word
            i += 2
        }
        while (sum >> 16) != 0 {
            sum = (sum & 0xFFFF) + (sum >> 16)
        }
        return ~UInt16(sum)
    }
}
