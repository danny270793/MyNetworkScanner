import SwiftUI

struct DeviceListView: View {
    let model: AppModel
    @Binding var editing: PresentedDevice?
    @State private var search = ""
    @State private var showingDetails = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                LazyVStack(spacing: 10) {
                    ForEach(filtered) { device in
                        Button {
                            editing = device
                        } label: {
                            DeviceRow(device: device, networkCount: model.networkCounts[device.device.id] ?? 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .background(.background)
        .navigationTitle(model.selectedNetwork.map { $0.name.isEmpty ? ($0.ssid ?? "Network") : $0.name } ?? "Devices")
        .searchable(text: $search, prompt: "Name, brand, IP or MAC")
        .refreshable { await model.reload() }
        .toolbar {
            ToolbarItem {
                Button("Network Details", systemImage: "info.circle") { showingDetails = true }
                    .disabled(model.selectedNetwork == nil)
            }
            #if os(macOS)
            ToolbarItem {
                Button("Scan", systemImage: "arrow.clockwise") {
                    Task { await model.scanNow() }
                }
                .disabled(model.isWorking)
                .help("Scan this network")
            }
            #endif
        }
        .sheet(isPresented: $showingDetails) {
            if let network = model.selectedNetwork {
                NetworkInfoView(network: network, known: model.devices.count, online: model.onlineCount)
            }
        }
        .overlay {
            if model.selectedNetwork != nil && model.devices.isEmpty && !model.isWorking {
                ContentUnavailableView(
                    "No devices yet",
                    systemImage: "antenna.radiowaves.left.and.right",
                    description: Text("Run a scan on this network to find its devices.")
                )
            } else if model.selectedNetwork == nil && !model.isWorking {
                ContentUnavailableView("Pick a network", systemImage: "sidebar.left")
            }
        }
    }

    private var filtered: [PresentedDevice] {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return model.devices }
        return model.devices.filter { device in
            [device.device.name, device.device.brand, device.device.owner, device.ip ?? "", device.device.mac, device.hostname ?? ""]
                .contains { $0.lowercased().contains(query) }
        }
    }
}

private struct DeviceRow: View {
    let device: PresentedDevice
    let networkCount: Int

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: DeviceIcon.from(device.device.icon).symbol)
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .frame(width: 34)

            VStack(alignment: .leading, spacing: 4) {
                Text(device.device.displayName)
                    .font(.headline)
                if let ip = device.ip {
                    Text(ip)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Text(device.device.mac)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                if !device.device.owner.isEmpty {
                    Text(device.device.owner)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                if !device.isOnline {
                    GlassChip(title: "Last seen \(device.lastSeen.formatted(.relative(presentation: .named)))", systemImage: "clock")
                }
                if networkCount > 1 {
                    GlassChip(title: "On \(networkCount) networks", systemImage: "rectangle.on.rectangle")
                }
            }
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: Design.rowRadius))
        .grayscale(device.isOnline ? 0 : 1)
        .opacity(device.isOnline ? 1 : 0.5)
        .accessibilityElement(children: .combine)
    }
}
