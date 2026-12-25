import Foundation

/// Finds the manufacturer of a device from the first three bytes of its MAC address,
/// using the IEEE list bundled with the package.
public enum Vendors {
    private static let table: [String: String] = {
        guard let url = Bundle.module.url(forResource: "oui", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var result: [String: String] = [:]
        result.reserveCapacity(40_000)
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: "\t", maxSplits: 1)
            if parts.count == 2 { result[String(parts[0])] = String(parts[1]) }
        }
        return result
    }()

    /// The manufacturer, or nil. Random MAC addresses (used by phones for privacy) are not
    /// assigned to any manufacturer, so they never match.
    public static func name(for mac: String) -> String? {
        let octets = mac.uppercased().split(separator: ":")
        guard octets.count == 6, let first = UInt8(octets[0], radix: 16) else { return nil }
        if first & 0x02 != 0 { return nil }
        let prefix = octets.prefix(3).joined()
        return table[prefix]
    }
}
