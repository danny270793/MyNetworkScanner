import Foundation
import Testing
@testable import NetworkKit

@Suite("Subnet")
struct SubnetTests {
    @Test func listsHostsWithoutNetworkAndBroadcast() {
        let subnet = Subnet(address: "192.168.1.20", netmask: "255.255.255.0")!
        #expect(subnet.cidr == "192.168.1.0/24")
        #expect(subnet.hosts.count == 254)
        #expect(subnet.hosts.first == "192.168.1.1")
        #expect(subnet.hosts.last == "192.168.1.254")
    }

    @Test func bigNetworksScanOnlyTheSlash24() {
        let range = Subnet.scanRange(address: "10.0.4.7", netmask: "255.255.0.0")!
        #expect(range.cidr == "10.0.4.0/24")
    }

    @Test func rejectsBadAddresses() {
        #expect(Subnet.parse("300.1.1.1") == nil)
        #expect(Subnet.parse("1.2.3") == nil)
    }
}

@Suite("ARP table")
struct ARPTests {
    @Test func parsesEntriesAndSkipsIncompleteOnes() {
        let output = """
        ? (192.168.1.1) at 0:1a:2b:3c:4d:5e on en0 ifscope [ethernet]
        ? (192.168.1.23) at a4:83:e7:1:2:3 on en0 ifscope [ethernet]
        ? (192.168.1.99) at (incomplete) on en0 ifscope [ethernet]
        ? (192.168.1.255) at ff:ff:ff:ff:ff:ff on en0 ifscope [ethernet]
        """
        let entries = ARPTable.parse(output)
        #expect(entries.count == 2)
        #expect(entries[0] == ARPEntry(ip: "192.168.1.1", mac: "00:1a:2b:3c:4d:5e"))
        #expect(entries[1].mac == "a4:83:e7:01:02:03")
    }
}

@Suite("Presentation")
struct PresentationTests {
    private func entry(lastSeen: Date) -> NetworkDeviceRecord {
        let device = DeviceRecord(id: UUID(), mac: "00:11:22:33:44:55", name: "TV", brand: "", owner: "")
        return NetworkDeviceRecord(
            networkID: UUID(), deviceID: device.id, ip: "192.168.1.8", hostname: nil,
            firstSeen: lastSeen, lastSeen: lastSeen, device: device
        )
    }

    @Test func onlineOnlyWhenSeenInTheLatestScan() {
        let scan = Date(timeIntervalSince1970: 1_000_000)
        #expect(PresentedDevice(entry: entry(lastSeen: scan), latestScan: scan).isOnline)
        #expect(!PresentedDevice(entry: entry(lastSeen: scan.addingTimeInterval(-600)), latestScan: scan).isOnline)
        #expect(!PresentedDevice(entry: entry(lastSeen: scan), latestScan: nil).isOnline)
    }

    @Test func titleNeverReplacesWhatTheUserTyped() {
        let entry = { (name: String, brand: String) -> PresentedDevice in
            let device = DeviceRecord(id: UUID(), mac: "00:11:22:33:44:55", name: name, brand: brand, owner: "")
            let record = NetworkDeviceRecord(
                networkID: UUID(), deviceID: device.id, ip: "192.168.1.8", hostname: "Dannys-iPhone.local",
                firstSeen: Date(), lastSeen: Date(), device: device
            )
            return PresentedDevice(entry: record, latestScan: nil)
        }
        #expect(entry("Living room TV", "").title == "Living room TV")
        #expect(entry("", "Samsung").title == "Samsung")
        #expect(entry("", "").title == "Dannys-iPhone.local")
    }

    @Test func displayNameFallsBackToBrandThenMAC() {
        var device = DeviceRecord(id: UUID(), mac: "aa:bb:cc:dd:ee:ff", name: "", brand: "", owner: "")
        #expect(device.displayName == "aa:bb:cc:dd:ee:ff")
        device.brand = "Samsung"
        #expect(device.displayName == "Samsung")
        device.name = "Living room TV"
        #expect(device.displayName == "Living room TV")
    }
}
