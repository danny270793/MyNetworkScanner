import SwiftUI

struct NetworkSidebar: View {
    let model: AppModel
    @State private var editing: NetworkRecord?
    @State private var deleting: NetworkRecord?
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
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) { deleting = network }
                            Button("Edit", systemImage: "pencil") { editing = network }
                                .tint(.blue)
                        }
                        .contextMenu {
                            Button("Edit…", systemImage: "pencil") { editing = network }
                            Button("Delete", systemImage: "trash", role: .destructive) { deleting = network }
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
            // Settings gets its own navigation stack, so Privacy Policy and the other
            // pages come back to Settings, not to the list.
            SettingsSheet(model: model)
        }
        .confirmationDialog(
            "Delete \(deleting.map { $0.name.isEmpty ? ($0.ssid ?? "this network") : $0.name } ?? "network")?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete Network", role: .destructive) {
                if let network = deleting {
                    Task { await model.delete(network) }
                }
                deleting = nil
            }
        } message: {
            Text("Its scan history is removed. The devices stay in your account.")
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

/// Settings in a sheet, with its own navigation stack so its pages pop back to Settings.
private struct SettingsSheet: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView(model: model)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}
