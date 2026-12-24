import Foundation

/// An IPv4 subnet, for example 192.168.1.0/24.
public struct Subnet: Hashable, Sendable {
    public let network: UInt32
    public let prefix: Int

    public init(network: UInt32, prefix: Int) {
        self.prefix = min(max(prefix, 0), 32)
        self.network = network & Subnet.mask(for: self.prefix)
    }

    /// Builds the subnet of an address and its netmask.
    public init?(address: String, netmask: String) {
        guard let ip = Subnet.parse(address), let mask = Subnet.parse(netmask) else { return nil }
        let prefix = mask.nonzeroBitCount
        self.init(network: ip, prefix: prefix)
    }

    /// The part of the subnet worth scanning. Big networks are cut down to the
    /// /24 that holds the address, so a scan never sends thousands of probes.
    public static func scanRange(address: String, netmask: String, maxPrefix: Int = 24) -> Subnet? {
        guard let whole = Subnet(address: address, netmask: netmask) else { return nil }
        guard whole.prefix < maxPrefix, let ip = parse(address) else { return whole }
        return Subnet(network: ip, prefix: maxPrefix)
    }

    /// The address as text with the prefix: "192.168.1.0/24".
    public var cidr: String { "\(Subnet.format(network))/\(prefix)" }

    /// Every host address in the subnet, without the network and broadcast addresses.
    public var hosts: [String] {
        let size = UInt64(1) << UInt64(32 - prefix)
        guard size > 2 else { return [] }
        let first = UInt64(network) + 1
        let last = UInt64(network) + size - 2
        return (first...last).map { Subnet.format(UInt32($0)) }
    }

    static func mask(for prefix: Int) -> UInt32 {
        prefix == 0 ? 0 : UInt32.max << UInt32(32 - prefix)
    }

    public static func parse(_ text: String) -> UInt32? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        var value: UInt32 = 0
        for part in parts {
            guard let octet = UInt8(part) else { return nil }
            value = (value << 8) | UInt32(octet)
        }
        return value
    }

    public static func format(_ value: UInt32) -> String {
        [24, 16, 8, 0].map { String((value >> UInt32($0)) & 0xFF) }.joined(separator: ".")
    }
}
