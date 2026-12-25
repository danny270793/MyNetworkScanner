import SwiftUI

struct NetworkSidebar: View {
    let model: AppModel
    @State private var editing: NetworkRecord?
    @State private var showingSettings = false

    var body: some View {
        List(selection: Binding(
            get: { model.selectedNetworkID },
            set: { id in Task { await model.selectNetwork(id) } }
        )) {
            Section("Your networks") {
                ForEach(model.networks) { network in
                    NetworkRow(network: network)
                        .tag(network.id)
                        .swipeActions {
                            Button("Edit", systemImage: "pencil") { editing = network }
                                .tint(.blue)
                        }
                        .contextMenu {
                            Button("Edit…", systemImage: "pencil") { editing = network }
                        }
                }
            }
        }
        .navigationTitle("Networks")
        .toolbar {
            ToolbarItem {
                Button("Settings", systemImage: "gearshape") { showingSettings = true }
            }
        }
        .overlay {
            if model.networks.isEmpty {
                ContentUnavailableView(
                    "No networks yet",
                    systemImage: "network",
                    description: Text("Scan a network from your Mac to add it here.")
                )
            }
        }
        .sheet(item: $editing) { network in
            NetworkEditorView(model: model, network: network)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(model: model)
        }
    }
}

private struct NetworkRow: View {
    let network: NetworkRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: NetworkIcon.from(network.icon).symbol)
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 4) {
                Text(network.name.isEmpty ? (network.ssid ?? "Network") : network.name)
                    .font(.headline)
                Text(network.subnet)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                if let scanned = network.lastScannedAt {
                    Text("Scanned \(scanned.formatted(.relative(presentation: .named)))")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
