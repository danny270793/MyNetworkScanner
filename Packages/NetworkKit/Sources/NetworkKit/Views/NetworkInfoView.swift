import SwiftUI

/// The details of a network: what the info button shows, so the page itself only shows the name.
struct NetworkInfoView: View {
    let network: NetworkRecord
    let known: Int
    let online: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Network") {
                    LabeledContent("Name", value: network.name.isEmpty ? "—" : network.name)
                    LabeledContent("Wi-Fi name", value: network.ssid ?? "—")
                    LabeledContent("Subnet") { Text(network.subnet).monospaced() }
                }
                Section("Gateway") {
                    LabeledContent("IP") { Text(network.gatewayIP).monospaced() }
                    LabeledContent("MAC") { Text(network.gatewayMAC.isEmpty ? "—" : network.gatewayMAC).monospaced() }
                }
                Section("Devices") {
                    LabeledContent("Online", value: "\(online)")
                    LabeledContent("Known on this network", value: "\(known)")
                    LabeledContent("Last scan") {
                        if let scanned = network.lastScannedAt {
                            Text(scanned.formatted(date: .abbreviated, time: .shortened))
                        } else {
                            Text("Never")
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Details")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
