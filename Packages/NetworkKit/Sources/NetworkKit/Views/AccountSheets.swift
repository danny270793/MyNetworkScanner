import SwiftUI

struct ChangeEmailSheet: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("New email", text: $email)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        #endif
                } footer: {
                    Text("A confirmation link is sent to the new address.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Change email")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            isSaving = true
                            if await model.changeEmail(to: email.trimmingCharacters(in: .whitespaces)) { dismiss() }
                            isSaving = false
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(!email.contains("@") || isSaving)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct ChangePasswordSheet: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var confirmation = ""
    @State private var isSaving = false

    private var isValid: Bool { password.count >= 6 && password == confirmation }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("New password", text: $password)
                        .textContentType(.newPassword)
                    SecureField("Repeat the password", text: $confirmation)
                        .textContentType(.newPassword)
                } footer: {
                    Text("Use at least 6 characters.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Change password")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            isSaving = true
                            if await model.changePassword(to: password) { dismiss() }
                            isSaving = false
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(!isValid || isSaving)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
