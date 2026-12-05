import SwiftUI
import SwiftData

struct AuthView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("currentUser") private var currentUser = ""
    @Query private var accounts: [Account]

    @State private var isRegister = false
    @State private var username = ""
    @State private var password = ""
    @State private var errorMessage: LocalizedStringKey?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.indigo.gradient)
                    .symbolEffect(.bounce, value: isRegister)
                Text("念念")
                    .font(.largeTitle.bold())
            }

            VStack(spacing: 12) {
                TextField("帳號", text: $username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("密碼", text: $password)
                    .textContentType(isRegister ? .newPassword : .password)
            }
            .textFieldStyle(.plain)
            .padding()
            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 16))
            .focused($focused)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .transition(.opacity)
            }

            Button(action: submit) {
                Text(isRegister ? "註冊" : "登入")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.indigo)
            .disabled(username.isEmpty || password.isEmpty)

            Button(isRegister ? "已有帳號" : "建立帳號") {
                withAnimation { isRegister.toggle(); errorMessage = nil }
            }
            .font(.subheadline)

            Spacer()
        }
        .padding(32)
        .animation(.snappy, value: errorMessage == nil)
    }

    private func submit() {
        let name = username.trimmingCharacters(in: .whitespaces).lowercased()
        let existing = accounts.first { $0.username == name }

        if isRegister {
            guard existing == nil else { errorMessage = "帳號已存在"; return }
            guard password.count >= 6 else { errorMessage = "密碼至少 6 碼"; return }
            context.insert(Account(username: name, password: password))
            try? context.save()
            currentUser = name
        } else {
            guard let existing, existing.verify(password) else {
                errorMessage = "帳號或密碼錯誤"
                return
            }
            currentUser = name
        }
    }
}
