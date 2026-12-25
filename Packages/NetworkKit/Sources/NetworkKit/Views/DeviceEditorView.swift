import SwiftUI

struct DeviceEditorView: View {
    let model: AppModel
    let device: DeviceRecord
    let ip: String?
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var brand: String
    @State private var owner: String
    @State private var icon: String

    init(model: AppModel, device: DeviceRecord, ip: String?) {
        self.model = model
        self.device = device
        self.ip = ip
        _name = State(initialValue: device.name)
        _brand = State(initialValue: device.brand)
        _owner = State(initialValue: device.owner)
        _icon = State(initialValue: device.icon)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("IP") {
                        Text(ip ?? "—").monospaced()
                    }
                    LabeledContent("MAC") {
                        Text(device.mac).monospaced()
                    }
                } header: {
                    Text("Address")
                } footer: {
                    Text("The MAC is how the app recognizes this device on any network. The IP is where it was on the last scan.")
                }

                Section("Details") {
                    TextField("Name", text: $name, prompt: Text("Living room TV"))
                    TextField("Brand", text: $brand, prompt: Text("Apple, Samsung…"))
                    TextField("Owner", text: $owner, prompt: Text("Who uses it"))
                }

                Section("Icon") {
                    IconGrid(options: DeviceIcon.allCases, selection: $icon)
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
                        updated.icon = icon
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
