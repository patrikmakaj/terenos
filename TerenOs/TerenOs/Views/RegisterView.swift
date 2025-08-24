import SwiftUI

struct RegisterView: View {
    @StateObject private var vm = RegisterViewModel()
    @FocusState private var focused: Field?

    enum Field { case username, email, password, confirm }

    var body: some View {
        VStack(spacing: 16) {
            Text("Create account")
                .font(.largeTitle).bold()

            TextField("Username", text: $vm.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(.username)
                .submitLabel(.next)
                .focused($focused, equals: .username)
                .onSubmit { focused = .email }
                .padding().overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary))

            TextField("Email", text: $vm.email)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .submitLabel(.next)
                .focused($focused, equals: .email)
                .onSubmit { focused = .password }
                .padding().overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary))

            SecureField("Password", text: $vm.password)
                .textContentType(.newPassword)
                .submitLabel(.next)
                .focused($focused, equals: .password)
                .onSubmit { focused = .confirm }
                .padding().overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary))

            SecureField("Confirm password", text: $vm.confirm)
                .textContentType(.newPassword)
                .submitLabel(.go)
                .focused($focused, equals: .confirm)
                .onSubmit { Task { await vm.register() } }
                .padding().overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary))

            if let err = vm.error {
                Text(err).foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                Task { await vm.register() }
            } label: {
                if vm.isLoading {
                    ProgressView()
                } else {
                    Text("Register").bold().frame(maxWidth: .infinity)
                }
            }
            .padding()
            .background(.blue)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .disabled(vm.isLoading)

            Spacer(minLength: 0)
        }
        .padding()
    }
}
