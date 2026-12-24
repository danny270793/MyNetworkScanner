import Foundation

/// One line of the ARP table: which MAC address answered for an IP.
public struct ARPEntry: Hashable, Sendable {
    public let ip: String
    public let mac: String
}

/// Reads the output of `arp -an`, which lists the devices this Mac has talked to.
public enum ARPTable {
    /// Lines look like `? (192.168.1.1) at 0:1a:2b:3c:4d:5e on en0 ifscope [ethernet]`.
    /// Incomplete entries and broadcast or multicast addresses are dropped.
    public static func parse(_ output: String) -> [ARPEntry] {
        let pattern = #/\((\d{1,3}(?:\.\d{1,3}){3})\) at ([0-9a-fA-F:]+)/#
        return output.split(separator: "\n").compactMap { line -> ARPEntry? in
            guard let match = line.firstMatch(of: pattern) else { return nil }
            let ip = String(match.1)
            guard let mac = normalize(mac: String(match.2)), isUnicast(mac) else { return nil }
            return ARPEntry(ip: ip, mac: mac)
        }
    }

    /// Writes a MAC the way the ARP command may print it, `0:1a:2b`, as `00:1a:2b`.
    public static func normalize(mac: String) -> String? {
        let octets = mac.split(separator: ":", omittingEmptySubsequences: false)
        guard octets.count == 6 else { return nil }
        var result: [String] = []
        for octet in octets {
            guard octet.count <= 2, UInt8(octet, radix: 16) != nil else { return nil }
            result.append(String(repeating: "0", count: 2 - octet.count) + octet.lowercased())
        }
        return result.joined(separator: ":")
    }

    static func isUnicast(_ mac: String) -> Bool {
        guard mac != "ff:ff:ff:ff:ff:ff", let first = UInt8(mac.prefix(2), radix: 16) else { return false }
        return first & 0x01 == 0
    }
}
