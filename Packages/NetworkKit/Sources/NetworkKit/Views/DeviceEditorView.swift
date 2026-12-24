import SwiftUI

struct DeviceEditorView: View {
    let model: AppModel
    let device: DeviceRecord
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var brand: String
    @State private var owner: String

    init(model: AppModel, device: DeviceRecord) {
        self.model = model
        self.device = device
        _name = State(initialValue: device.name)
        _brand = State(initialValue: device.brand)
        _owner = State(initialValue: device.owner)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("MAC", value: device.mac)
                        .font(.body.monospaced())
                } footer: {
                    Text("The MAC is how the app recognizes this device on any network.")
                }

                Section("Details") {
                    TextField("Name", text: $name, prompt: Text("Living room TV"))
                    TextField("Brand", text: $brand, prompt: Text("Apple, Samsung…"))
                    TextField("Owner", text: $owner, prompt: Text("Who uses it"))
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Device")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = device
                        updated.name = name.trimmingCharacters(in: .whitespaces)
                        updated.brand = brand.trimmingCharacters(in: .whitespaces)
                        updated.owner = owner.trimmingCharacters(in: .whitespaces)
                        Task {
                            await model.save(updated)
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
