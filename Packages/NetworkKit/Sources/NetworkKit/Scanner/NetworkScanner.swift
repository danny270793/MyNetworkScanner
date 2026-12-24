#if os(macOS)
import CoreWLAN
import Darwin
import Foundation
import Network

/// Lets only the first caller through, so a continuation is resumed once.
private final class OnceFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var claimed = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if claimed { return false }
        claimed = true
        return true
    }
}

/// The network the Mac is connected to right now.
public struct CurrentNetwork: Sendable {
    public let interface: String
    public let address: String
    public let netmask: String
    public let gatewayIP: String
    public let ssid: String?
}

public enum NetworkScanError: LocalizedError {
    case noNetwork
    case scanFailed(String)

    public var errorDescription: String? {
        switch self {
        case .noNetwork: "This Mac is not connected to a network."
        case .scanFailed(let reason): "The scan failed: \(reason)"
        }
    }
}

/// Finds the current network and the devices on it. It uses the system tools that
/// every Mac has (`route`, `ping`, `arp`), so the app needs no special privileges.
/// The app is not sandboxed, because `ping` runs as a separate process.
public enum NetworkScanner {
    /// Probes every host of the current subnet, then reads the ARP table to learn
    /// each responding device's MAC address.
    public static func scan() async throws -> ScanResult {
        guard let current = try await currentNetwork() else { throw NetworkScanError.noNetwork }
        guard let range = Subnet.scanRange(address: current.address, netmask: current.netmask) else {
            throw NetworkScanError.scanFailed("unreadable address or netmask")
        }

        let alive = await probe(range.hosts)
        var arp = arpEntries()
        if arp.isEmpty {
            // Fall back to the text the arp tool prints, which works once the app has
            // the Local Network permission.
            arp = ARPTable.parse((try? await run("/usr/sbin/arp", ["-an"])) ?? "")
        }
        let gatewayMAC = arp.first { $0.ip == current.gatewayIP }?.mac ?? ""

        // A device is in the scan when it answered a probe or is in the ARP table.
        let inRange = Set(range.hosts)
        let macs = Dictionary(arp.filter { inRange.contains($0.ip) }.map { ($0.ip, $0.mac) }, uniquingKeysWith: { first, _ in first })
        let ips = Set(alive).union(macs.keys).filter { inRange.contains($0) }

        var devices: [ScanResult.Found] = []
        for ip in ips.sorted(by: { (Subnet.parse($0) ?? 0) < (Subnet.parse($1) ?? 0) }) {
            guard let mac = macs[ip] else { continue }
            devices.append(ScanResult.Found(ip: ip, mac: mac, hostname: reverseLookup(ip)))
        }

        var result = ScanResult(
            ssid: current.ssid,
            subnet: range.cidr,
            gatewayIP: current.gatewayIP,
            gatewayMAC: gatewayMAC,
            devices: devices,
            scannedAt: Date()
        )
        result.answeredProbe = alive.count
        result.macsReadable = macs.count
        return result
    }

    /// macOS asks for Local Network access the first time an app talks to a device
    /// on the LAN. Without that permission the ARP table is hidden, so the app
    /// asks once at launch by opening a connection to the gateway.
    public static func requestLocalNetworkAccess() async {
        // A Bonjour search is the most reliable way to make macOS show its prompt.
        let browser = NWBrowser(for: .bonjour(type: "_http._tcp", domain: nil), using: .tcp)
        browser.start(queue: .global())
        defer { browser.cancel() }
        guard let current = try? await currentNetwork() else { return }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let connection = NWConnection(host: NWEndpoint.Host(current.gatewayIP), port: 80, using: .tcp)
            let once = OnceFlag()
            let finish = {
                guard once.claim() else { return }
                connection.cancel()
                continuation.resume()
            }
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready, .failed, .waiting: finish()
                default: break
                }
            }
            connection.start(queue: .global())
            DispatchQueue.global().asyncAfter(deadline: .now() + 5) { finish() }
        }
    }

    // MARK: Current network

    static func currentNetwork() async throws -> CurrentNetwork? {
        let route = try await run("/sbin/route", ["-n", "get", "default"])
        guard let interface = field("interface", in: route), let gateway = field("gateway", in: route) else {
            return nil
        }
        guard let address = interfaceAddress(interface) else { return nil }
        let ssid = CWWiFiClient.shared().interface(withName: interface)?.ssid()
        return CurrentNetwork(
            interface: interface,
            address: address.address,
            netmask: address.netmask,
            gatewayIP: gateway,
            ssid: ssid
        )
    }

    static func field(_ name: String, in text: String) -> String? {
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2, parts[0] == name { return parts[1] }
        }
        return nil
    }

    /// The IPv4 address and netmask of one interface, read with getifaddrs.
    static func interfaceAddress(_ name: String) -> (address: String, netmask: String)? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return nil }
        defer { freeifaddrs(list) }

        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let entry = pointer.pointee
            guard String(cString: entry.ifa_name) == name,
                  let addr = entry.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET),
                  let mask = entry.ifa_netmask else { continue }
            return (ipv4String(addr), ipv4String(mask))
        }
        return nil
    }

    static func ipv4String(_ pointer: UnsafeMutablePointer<sockaddr>) -> String {
        pointer.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { sin in
            var address = sin.pointee.sin_addr
            var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
            inet_ntop(AF_INET, &address, &buffer, socklen_t(INET_ADDRSTRLEN))
            return String(cString: buffer)
        }
    }

    // MARK: Probing and ARP

    /// Pings each host, a few at a time. Returns the addresses that answered.
    static func probe(_ hosts: [String]) async -> [String] {
        await withTaskGroup(of: String?.self) { group in
            var iterator = hosts.makeIterator()
            var found: [String] = []
            for _ in 0..<64 {
                guard let host = iterator.next() else { break }
                group.addTask { await ping(host) ? host : nil }
            }
            while let result = await group.next() {
                if let host = result { found.append(host) }
                if let host = iterator.next() {
                    group.addTask { await ping(host) ? host : nil }
                }
            }
            return found
        }
    }

    static func ping(_ host: String) async -> Bool {
        await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/sbin/ping")
            process.arguments = ["-c", "1", "-W", "800", host]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            process.terminationHandler = { finished in
                continuation.resume(returning: finished.terminationStatus == 0)
            }
            do {
                try process.run()
            } catch {
                continuation.resume(returning: false)
            }
        }
    }

    /// Reads the ARP table straight from the kernel's routing socket, the same data
    /// `arp -an` prints. Reading it directly does not depend on a child process.
    static func arpEntries() -> [ARPEntry] {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, AF_INET, NET_RT_FLAGS, RTF_LLINFO]
        var length = 0
        guard sysctl(&mib, UInt32(mib.count), nil, &length, nil, 0) == 0, length > 0 else { return [] }
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&mib, UInt32(mib.count), &buffer, &length, nil, 0) == 0 else { return [] }

        var entries: [ARPEntry] = []
        buffer.withUnsafeBytes { raw in
            var offset = 0
            while offset < length {
                let header = raw.loadUnaligned(fromByteOffset: offset, as: rt_msghdr.self)
                let messageLength = Int(header.rtm_msglen)
                guard messageLength > 0 else { break }
                var cursor = offset + MemoryLayout<rt_msghdr>.size
                var ip: String?
                var mac: String?
                // The addresses follow the header in a fixed order: destination first, then gateway.
                for bit in 0..<2 where header.rtm_addrs & (1 << bit) != 0 {
                    let base = raw.baseAddress!.advanced(by: cursor)
                    let family = base.assumingMemoryBound(to: sockaddr.self).pointee.sa_family
                    let length = Int(base.assumingMemoryBound(to: sockaddr.self).pointee.sa_len)
                    if bit == 0, family == UInt8(AF_INET) {
                        var sin = base.loadUnaligned(as: sockaddr_in.self)
                        var text = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                        inet_ntop(AF_INET, &sin.sin_addr, &text, socklen_t(INET_ADDRSTRLEN))
                        ip = String(cString: text)
                    }
                    if bit == 1, family == UInt8(AF_LINK) {
                        let dataOffset = MemoryLayout<sockaddr_dl>.offset(of: \.sdl_data) ?? 8
                        let link = base.loadUnaligned(as: sockaddr_dl.self)
                        let addressLength = Int(link.sdl_alen)
                        if addressLength == 6 {
                            let start = dataOffset + Int(link.sdl_nlen)
                            let bytes = (0..<addressLength).map { raw.load(fromByteOffset: cursor + start + $0, as: UInt8.self) }
                            mac = bytes.map { String(format: "%02x", $0) }.joined(separator: ":")
                        }
                    }
                    cursor += length > 0 ? (length + 3) & ~3 : 4
                }
                if let ip, let mac, ARPTable.isUnicast(mac) {
                    entries.append(ARPEntry(ip: ip, mac: mac))
                }
                offset += messageLength
            }
        }
        return entries
    }

    static func reverseLookup(_ ip: String) -> String? {
        guard let address = Subnet.parse(ip) else { return nil }
        var sin = sockaddr_in()
        sin.sin_family = sa_family_t(AF_INET)
        sin.sin_addr.s_addr = address.bigEndian
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let result = withUnsafePointer(to: &sin) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { generic in
                getnameinfo(generic, socklen_t(MemoryLayout<sockaddr_in>.size), &host, socklen_t(host.count), nil, 0, NI_NAMEREQD)
            }
        }
        return result == 0 ? String(cString: host) : nil
    }

    /// Runs a tool and returns what it printed. The output is read before the process
    /// is waited for, so a long listing can never fill the pipe and block the tool.
    static func run(_ path: String, _ arguments: [String]) async throws -> String {
        try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
            } catch {
                throw NetworkScanError.scanFailed(error.localizedDescription)
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return String(decoding: data, as: UTF8.self)
        }.value
    }
}
#endif
