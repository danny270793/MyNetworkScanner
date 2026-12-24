import SwiftUI

struct NetworkSidebar: View {
    let model: AppModel
    @State private var renaming: NetworkRecord?
    @State private var newName = ""

    var body: some View {
        List(selection: Binding(
            get: { model.selectedNetworkID },
            set: { id in Task { await model.selectNetwork(id) } }
        )) {
            Section("Your networks") {
                ForEach(model.networks) { network in
                    NetworkRow(network: network)
                        .tag(network.id)
                        .contextMenu {
                            Button("Rename…", systemImage: "pencil") {
                                newName = network.name
                                renaming = network
                            }
                        }
                }
            }
        }
        .navigationTitle("Networks")
        .toolbar {
            ToolbarItem {
                Button("Sign Out", systemImage: "rectangle.portrait.and.arrow.right") {
                    Task { await model.signOut() }
                }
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
        .alert("Rename network", isPresented: Binding(
            get: { renaming != nil },
            set: { if !$0 { renaming = nil } }
        )) {
            TextField("Name", text: $newName)
            Button("Save") {
                if let network = renaming {
                    Task { await model.rename(network, to: newName) }
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }
}

private struct NetworkRow: View {
    let network: NetworkRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(network.name.isEmpty ? (network.ssid ?? "Network") : network.name)
                .font(.headline)
            Text(network.subnet)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            if let scanned = network.lastScannedAt {
                Text("Scanned \(scanned, format: .relative(presentation: .named))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}
