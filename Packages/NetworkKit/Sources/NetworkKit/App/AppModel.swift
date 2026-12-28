import Foundation
import Observation

/// The state the screens read. Every change goes through here, then to Supabase.
@MainActor
@Observable
public final class AppModel {
    public enum Phase: Equatable {
        case loading
        case signedOut
        case signedIn(email: String)
    }

    public let appLock = AppLock()
    public let preferences = AppPreferences()
    public private(set) var phase: Phase = .loading
    public private(set) var networks: [NetworkRecord] = []
    public var selectedNetworkID: NetworkRecord.ID?
    public private(set) var devices: [PresentedDevice] = []
    public private(set) var networkCounts: [UUID: Int] = [:]
    public private(set) var isWorking = false
    /// False until the account has been fetched once, so screens show a loader instead of "empty".
    public private(set) var hasLoaded = false
    public var message: String?
    /// Set when devices answered but macOS would not give their MAC addresses.
    public var needsLocalNetwork = false

    public internal(set) var lastScanDate: Date?
    var autoScanTask: Task<Void, Never>?

    private let repository: NetworkRepository?
    private let setupError: String?

    public init(repository: NetworkRepository?, setupError: String?) {
        self.repository = repository
        self.setupError = setupError
    }

    /// Builds the model from Config/Supabase.xcconfig. A missing config is reported on the login screen.
    public static func live() -> AppModel {
        do {
            return AppModel(repository: NetworkRepository(client: try SupabaseConfig.makeClient()), setupError: nil)
        } catch {
            return AppModel(repository: nil, setupError: error.localizedDescription)
        }
    }

    public var selectedNetwork: NetworkRecord? {
        networks.first { $0.id == selectedNetworkID }
    }

    public var onlineCount: Int { devices.filter(\.isOnline).count }

    public var accountEmail: String? {
        if case .signedIn(let email) = phase { return email }
        return nil
    }

    // MARK: Session

    public func start() async {
        guard let repository else {
            phase = .signedOut
            message = setupError
            return
        }
        if let email = await repository.restoredEmail() {
            phase = .signedIn(email: email)
            appLock.lockIfNeeded()
            await reload()
        } else {
            phase = .signedOut
        }
    }

    public func signIn(email: String, password: String) async {
        guard let repository else { message = setupError; return }
        await perform {
            try await repository.signIn(email: email.trimmingCharacters(in: .whitespaces), password: password)
            self.phase = .signedIn(email: email)
            await self.reload()
        }
    }

    /// Returns true when the change was accepted, so the sheet can close.
    public func changeEmail(to email: String) async -> Bool {
        guard let repository else { return false }
        do {
            try await repository.changeEmail(to: email)
            message = "Check your inbox to confirm the new email address."
            return true
        } catch {
            message = error.localizedDescription
            return false
        }
    }

    public func changePassword(to password: String) async -> Bool {
        guard let repository else { return false }
        do {
            try await repository.changePassword(to: password)
            message = "Your password was changed."
            return true
        } catch {
            message = error.localizedDescription
            return false
        }
    }

    public func signOut() async {
        guard let repository else { return }
        try? await repository.signOut()
        networks = []
        devices = []
        networkCounts = [:]
        selectedNetworkID = nil
        phase = .signedOut
    }

    // MARK: Loading

    public func reload() async {
        await fetchAccount()
        hasLoaded = true
    }

    private func fetchAccount() async {
        guard let repository else { return }
        await perform {
            self.networks = try await repository.networks()
            if self.selectedNetworkID == nil || self.selectedNetwork == nil {
                self.selectedNetworkID = self.networks.first?.id
            }
            let links = try await repository.links()
            self.networkCounts = Dictionary(grouping: links, by: \.deviceID).mapValues(\.count)
            try await self.loadDevices()
        }
    }

    public func selectNetwork(_ id: NetworkRecord.ID?) async {
        selectedNetworkID = id
        await perform { try await self.loadDevices() }
    }

    func loadDevices() async throws {
        guard let repository, let network = selectedNetwork else {
            devices = []
            return
        }
        let entries = try await repository.devices(on: network)
        devices = entries
            .map { PresentedDevice(entry: $0, latestScan: network.lastScannedAt) }
            .sorted { lhs, rhs in
                if lhs.isOnline != rhs.isOnline { return lhs.isOnline }
                return lhs.device.displayName.localizedCaseInsensitiveCompare(rhs.device.displayName) == .orderedAscending
            }
    }

    // MARK: Edits

    public func save(_ device: DeviceRecord) async {
        guard let repository else { return }
        await perform {
            try await repository.updateDevice(device)
            try await self.loadDevices()
        }
    }

    public func delete(_ network: NetworkRecord) async {
        guard let repository else { return }
        await perform {
            try await repository.deleteNetwork(network)
            try await self.reload()
        }
    }

    public func edit(_ network: NetworkRecord) async {
        guard let repository else { return }
        await perform {
            try await repository.updateNetwork(network)
            try await self.reload()
        }
    }

    // MARK: Helpers

    func perform(_ work: () async throws -> Void) async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await work()
        } catch where Self.isCancellation(error) {
            // The screen that asked for this went away. Nothing failed, so say nothing.
        } catch {
            message = error.localizedDescription
        }
    }

    nonisolated static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}

#if os(macOS)
extension AppModel {
    /// Scans the network this Mac is on, saves the result, and reloads the screen.
    /// A silent scan is for the background timer: it never changes the selection or shows alerts.
    public func scanNow(silent: Bool = false) async {
        guard let repository else { return }
        if silent {
            guard !isWorking else { return }
            isWorking = true
            defer { isWorking = false }
            do {
                let scan = try await NetworkScanner.scan()
                _ = try await repository.save(scan)
                try await loadAccountKeepingSelection()
            } catch {}
            lastScanDate = Date()
            return
        }
        await perform {
            let scan = try await NetworkScanner.scan()
            let saved = try await repository.save(scan)
            try await self.reload()
            await self.selectNetwork(saved.id)
            self.lastScanDate = Date()
            if scan.devices.isEmpty && scan.answeredProbe > 0 {
                self.needsLocalNetwork = true
            } else if scan.ssid == nil {
                self.message = "Found \(scan.devices.count) devices on \(scan.subnet). The Wi-Fi name is hidden: allow Location for Network Monitor in System Settings to show it."
            } else {
                self.message = "Found \(scan.devices.count) devices on \(scan.subnet)."
            }
        }
    }

    /// Starts the timer that rescans in the background at the interval chosen in Settings.
    public func startAutoScan() {
        guard autoScanTask == nil else { return }
        lastScanDate = Date()
        autoScanTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                guard let self else { return }
                guard case .signedIn = self.phase,
                      let interval = self.preferences.scanInterval.seconds,
                      !self.appLock.isLocked,
                      Date().timeIntervalSince(self.lastScanDate ?? .distantPast) >= interval
                else { continue }
                await self.scanNow(silent: true)
            }
        }
    }

    private func loadAccountKeepingSelection() async throws {
        guard let repository else { return }
        networks = try await repository.networks()
        let links = try await repository.links()
        networkCounts = Dictionary(grouping: links, by: \.deviceID).mapValues(\.count)
        try await loadDevices()
    }
}
#endif
