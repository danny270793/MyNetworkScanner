import SwiftUI

struct LoginView: View {
    let model: AppModel
    @State private var email = ""
    @State private var password = ""
    @State private var isSigningIn = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo.opacity(0.35), .teal.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 10) {
                    Image(systemName: "wifi.router")
                        .font(.system(size: 52, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                    Text("Network Monitor")
                        .font(.largeTitle.bold())
                    Text("Sign in to see the networks you own.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        #endif
                        .textFieldStyle(.plain)
                        .padding(14)
                        .glassEffect(.regular, in: .rect(cornerRadius: Design.rowRadius))

                    SecureField("Password", text: $password)
                        .textContentType(.password)
                        .textFieldStyle(.plain)
                        .padding(14)
                        .glassEffect(.regular, in: .rect(cornerRadius: Design.rowRadius))

                    Button {
                        Task {
                            isSigningIn = true
                            await model.signIn(email: email, password: password)
                            isSigningIn = false
                        }
                    } label: {
                        Group {
                            if isSigningIn {
                                ProgressView()
                            } else {
                                Text("Sign In").font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .disabled(email.isEmpty || password.isEmpty || isSigningIn)
                }
                .frame(maxWidth: 360)
            }
            .padding(32)
        }
    }
}
