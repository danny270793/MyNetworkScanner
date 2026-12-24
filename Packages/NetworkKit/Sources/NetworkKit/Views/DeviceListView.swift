import SwiftUI

struct DeviceListView: View {
    let model: AppModel
    @Binding var editing: DeviceRecord?
    @State private var search = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let network = model.selectedNetwork {
                    NetworkHeader(network: network, online: model.onlineCount, total: model.devices.count)
                }

                LazyVStack(spacing: 10) {
                    ForEach(filtered) { device in
                        Button {
                            editing = device.device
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

private struct NetworkHeader: View {
    let network: NetworkRecord
    let online: Int
    let total: Int

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "wifi")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                    VStack(alignment: .leading) {
                        Text(network.name.isEmpty ? (network.ssid ?? "Network") : network.name)
                            .font(.title2.bold())
                        Text(network.subnet)
                            .font(.subheadline.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    GlassChip(title: "\(online) online", systemImage: "circle.fill", tint: .green)
                    GlassChip(title: "\(total) known", systemImage: "list.bullet")
                    GlassChip(title: "Gateway \(network.gatewayIP)", systemImage: "point.3.connected.trianglepath.dotted")
                }
            }
            .glassCard()
        }
    }
}

private struct DeviceRow: View {
    let device: PresentedDevice
    let networkCount: Int

    var body: some View {
        HStack(spacing: 14) {
            StatusDot(isOnline: device.isOnline)

            Image(systemName: device.device.brand.isEmpty ? "desktopcomputer" : "shippingbox")
                .font(.title3)
                .foregroundStyle(device.isOnline ? .primary : .secondary)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(device.device.displayName)
                    .font(.headline)
                    .foregroundStyle(device.isOnline ? .primary : .secondary)
                HStack(spacing: 6) {
                    if let ip = device.ip {
                        Text(ip).font(.caption.monospaced())
                    }
                    Text(device.device.mac).font(.caption.monospaced())
                }
                .foregroundStyle(.secondary)
                if !device.device.owner.isEmpty {
                    Text(device.device.owner)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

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
        .opacity(device.isOnline ? 1 : 0.6)
        .accessibilityElement(children: .combine)
    }
}
