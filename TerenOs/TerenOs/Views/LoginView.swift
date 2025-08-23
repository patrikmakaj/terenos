import SwiftUI

struct LoginView: View {
    @StateObject var vm = LoginViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField("Email", text: $vm.email)
                    .modifier(EmailFieldStyle())

                SecureField("Password", text: $vm.password)
                    .modifier(RoundedTextFieldStyle())

                Button {
                    Task { await vm.submit() }
                } label: {
                    if vm.loading { ProgressView() } else { Text("Login") }
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.email.isEmpty || vm.password.isEmpty || vm.loading)

                if let e = vm.error {
                    Text(e).foregroundColor(.red).font(.footnote)
                }

                NavigationLink("Register", destination: RegisterView())
                    .padding(.top, 8)
            }
            .padding()
            .navigationTitle("Sign in")
        }
    }
}

private struct EmailFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 15.0, *) {
            content
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .textFieldStyle(.roundedBorder)
        } else {
            content
                .autocapitalization(.none)
                .keyboardType(.emailAddress)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
        #else
        content
        #endif
    }
}

private struct RoundedTextFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 15.0, *) {
            content.textFieldStyle(.roundedBorder)
        } else {
            content.textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }
}
