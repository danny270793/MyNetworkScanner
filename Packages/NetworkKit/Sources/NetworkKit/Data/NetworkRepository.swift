import Foundation
import Supabase

/// Everything the app reads and writes in Supabase. Row level security already keeps
/// every query to the signed-in account, so the code never filters by user.
public final class NetworkRepository: Sendable {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    // MARK: Account

    public func signIn(email: String, password: String) async throws {
        _ = try await client.auth.signIn(email: email, password: password)
    }

    /// Supabase sends a confirmation link; the address changes once it is opened.
    public func changeEmail(to email: String) async throws {
        _ = try await client.auth.update(user: UserAttributes(email: email))
    }

    public func changePassword(to password: String) async throws {
        _ = try await client.auth.update(user: UserAttributes(password: password))
    }

    public func signOut() async throws {
        try await client.auth.signOut()
    }

    /// The email of the stored session, or nil when nobody is signed in.
    public func restoredEmail() async -> String? {
        try? await client.auth.session.user.email
    }

    // MARK: Reads

    public func networks() async throws -> [NetworkRecord] {
        try await client.from("nm_networks")
            .select()
            .order("created_at", ascending: true)
            .execute()
            .value
    }

    public func devices(on network: NetworkRecord) async throws -> [NetworkDeviceRecord] {
        try await client.from("nm_network_devices")
            .select("network_id, device_id, ip, hostname, first_seen, last_seen, nm_devices(*)")
            .eq("network_id", value: network.id)
            .execute()
            .value
    }

    /// Which device was seen on which network, to show how many networks each device is on.
    public func links() async throws -> [DeviceLink] {
        try await client.from("nm_network_devices").select("network_id, device_id").execute().value
    }

    /// Every device of the account. A device seen on another network keeps its name here.
    public func allDevices() async throws -> [DeviceRecord] {
        try await client.from("nm_devices").select().execute().value
    }

    // MARK: Edits

    public func updateDevice(_ device: DeviceRecord) async throws {
        try await client.from("nm_devices")
            .update(DeviceEdit(name: device.name, brand: device.brand, owner: device.owner, icon: device.icon, updatedAt: Date()))
            .eq("id", value: device.id)
            .execute()
    }

    public func deleteNetwork(_ network: NetworkRecord) async throws {
        try await client.from("nm_networks")
            .delete()
            .eq("id", value: network.id)
            .execute()
    }

    public func updateNetwork(_ network: NetworkRecord) async throws {
        try await client.from("nm_networks")
            .update(NetworkEdit(name: network.name, icon: network.icon))
            .eq("id", value: network.id)
            .execute()
    }

    // MARK: Saving a scan

    /// Saves what a scan found: the network, any new devices, and which device was
    /// seen on this network at this time. Devices not in the scan keep their old time,
    /// so they show as offline.
    public func save(_ scan: ScanResult) async throws -> NetworkRecord {
        let network: NetworkRecord = try await client.from("nm_networks")
            .upsert(
                NetworkUpsert(
                    ssid: scan.ssid,
                    subnet: scan.subnet,
                    gatewayIP: scan.gatewayIP,
                    gatewayMAC: scan.gatewayMAC,
                    lastScannedAt: scan.scannedAt
                ),
                onConflict: "user_id,gateway_mac,subnet"
            )
            .select()
            .single()
            .execute()
            .value

        let existing = try await allDevices()
        var known = Dictionary(uniqueKeysWithValues: existing.map { ($0.mac, $0.id) })
        for record in existing where record.brand.isEmpty {
            // Fill in the manufacturer only where no brand is set, so a brand you typed is never replaced.
            guard let vendor = Vendors.name(for: record.mac) else { continue }
            var updated = record
            updated.brand = vendor
            try await updateDevice(updated)
        }
        for found in scan.devices where known[found.mac] == nil {
            let created: DeviceRecord = try await client.from("nm_devices")
                .insert(NewDevice(mac: found.mac, brand: Vendors.name(for: found.mac) ?? ""))
                .select()
                .single()
                .execute()
                .value
            known[found.mac] = created.id
        }

        let links = scan.devices.compactMap { found -> NetworkDeviceUpsert? in
            guard let deviceID = known[found.mac] else { return nil }
            return NetworkDeviceUpsert(
                networkID: network.id,
                deviceID: deviceID,
                ip: found.ip,
                hostname: found.hostname,
                lastSeen: scan.scannedAt
            )
        }
        if !links.isEmpty {
            try await client.from("nm_network_devices")
                .upsert(links, onConflict: "network_id,device_id")
                .execute()
        }
        return network
    }
}

// MARK: Payloads

public struct DeviceLink: Codable, Hashable, Sendable {
    public let networkID: UUID
    public let deviceID: UUID

    enum CodingKeys: String, CodingKey {
        case networkID = "network_id"
        case deviceID = "device_id"
    }
}

private struct NetworkUpsert: Encodable {
    let ssid: String?
    let subnet: String
    let gatewayIP: String
    let gatewayMAC: String
    let lastScannedAt: Date

    enum CodingKeys: String, CodingKey {
        case ssid, subnet
        case gatewayIP = "gateway_ip"
        case gatewayMAC = "gateway_mac"
        case lastScannedAt = "last_scanned_at"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        // A scan without Location access cannot read the Wi-Fi name. Leaving the key out keeps the stored name.
        try container.encodeIfPresent(ssid, forKey: .ssid)
        try container.encode(subnet, forKey: .subnet)
        try container.encode(gatewayIP, forKey: .gatewayIP)
        try container.encode(gatewayMAC, forKey: .gatewayMAC)
        try container.encode(lastScannedAt, forKey: .lastScannedAt)
    }
}

private struct NewDevice: Encodable {
    let mac: String
    let brand: String
}

private struct NetworkEdit: Encodable {
    let name: String
    let icon: String
}

private struct DeviceEdit: Encodable {
    let name: String
    let brand: String
    let owner: String
    let icon: String
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case name, brand, owner, icon
        case updatedAt = "updated_at"
    }
}

private struct NetworkDeviceUpsert: Encodable {
    let networkID: UUID
    let deviceID: UUID
    let ip: String
    let hostname: String?
    let lastSeen: Date

    enum CodingKeys: String, CodingKey {
        case networkID = "network_id"
        case deviceID = "device_id"
        case ip, hostname
        case lastSeen = "last_seen"
    }
}
