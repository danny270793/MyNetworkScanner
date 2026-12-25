import SwiftUI

/// Rename a network and choose its icon.
struct NetworkEditorView: View {
    let model: AppModel
    let network: NetworkRecord
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var icon: String

    init(model: AppModel, network: NetworkRecord) {
        self.model = model
        self.network = network
        _name = State(initialValue: network.name)
        _icon = State(initialValue: network.icon)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $name, prompt: Text(network.ssid ?? network.subnet))
                }
                Section("Icon") {
                    IconGrid(options: NetworkIcon.allCases, selection: $icon)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Network")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = network
                        updated.name = name.trimmingCharacters(in: .whitespaces)
                        updated.icon = icon
                        Task {
                            await model.edit(updated)
                            dismiss()
                        }
                    }
                    .buttonStyle(.glassProminent)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
