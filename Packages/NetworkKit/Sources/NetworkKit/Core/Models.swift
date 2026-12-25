import Foundation

/// A network you own, as stored in `nm_networks`.
public struct NetworkRecord: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var ssid: String?
    public var subnet: String
    public var gatewayIP: String
    public var gatewayMAC: String
    public var lastScannedAt: Date?
    public var icon: String = NetworkIcon.network.rawValue

    enum CodingKeys: String, CodingKey {
        case id, name, ssid, subnet
        case gatewayIP = "gateway_ip"
        case gatewayMAC = "gateway_mac"
        case lastScannedAt = "last_scanned_at"
        case icon
    }
}

/// A physical device, as stored in `nm_devices`. The name, brand and owner are yours.
public struct DeviceRecord: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let mac: String
    public var name: String
    public var brand: String
    public var owner: String
    public var icon: String = DeviceIcon.other.rawValue

    public var displayName: String {
        if !name.isEmpty { return name }
        return brand.isEmpty ? mac : brand
    }
}

/// One device seen on one network, as stored in `nm_network_devices`.
public struct NetworkDeviceRecord: Codable, Identifiable, Hashable, Sendable {
    public var id: String { "\(networkID.uuidString)-\(deviceID.uuidString)" }
    public let networkID: UUID
    public let deviceID: UUID
    public let ip: String?
    public let hostname: String?
    public let firstSeen: Date
    public let lastSeen: Date
    public let device: DeviceRecord

    enum CodingKeys: String, CodingKey {
        case networkID = "network_id"
        case deviceID = "device_id"
        case ip, hostname
        case firstSeen = "first_seen"
        case lastSeen = "last_seen"
        case device = "nm_devices"
    }
}

/// A device as the list shows it: online when it answered the latest scan.
public struct PresentedDevice: Identifiable, Hashable, Sendable {
    public var id: UUID { device.id }
    public let device: DeviceRecord
    public let ip: String?
    public let hostname: String?
    public let lastSeen: Date
    public let isOnline: Bool

    /// The name to show. Values you typed always win; a hostname from the network is only a fallback.
    public var title: String {
        if !device.name.isEmpty { return device.name }
        if !device.brand.isEmpty { return device.brand }
        if let hostname, !hostname.isEmpty { return hostname }
        return device.mac
    }

    public init(entry: NetworkDeviceRecord, latestScan: Date?) {
        device = entry.device
        ip = entry.ip
        hostname = entry.hostname
        lastSeen = entry.lastSeen
        // A device is online when it answered the most recent scan of this network.
        if let latestScan {
            isOnline = abs(entry.lastSeen.timeIntervalSince(latestScan)) < 1
        } else {
            isOnline = false
        }
    }
}

/// What one scan found on the network, before it is saved.
public struct ScanResult: Sendable {
    public struct Found: Sendable, Hashable {
        public let ip: String
        public let mac: String
        public let hostname: String?
    }

    public let ssid: String?
    public let subnet: String
    public let gatewayIP: String
    public let gatewayMAC: String
    public let devices: [Found]
    public let scannedAt: Date
    /// How many addresses answered a probe, and how many of those had a readable MAC.
    public var answeredProbe: Int = 0
    public var macsReadable: Int = 0
}
