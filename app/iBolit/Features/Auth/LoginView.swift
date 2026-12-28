import SwiftUI

struct LoginView: View {
    @StateObject var viewModel: AuthViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                BrandHeader().padding(.bottom, 12)
                Text(viewModel.isSignup ? "Create account" : "Welcome back").font(.largeTitle1)
                Text("A little care goes a long way.").foregroundStyle(Theme.textSecondary)

                if viewModel.isSignup { field("Full name", text: $viewModel.fullName) }
                field("Phone", text: $viewModel.phone, keyboard: .phonePad)
                SecureField("Password", text: $viewModel.password)
                    .padding().background(.white, in: RoundedRectangle(cornerRadius: 14))

                if viewModel.isSignup { termsCheckbox }

                if let e = viewModel.errorMessage { Text(e).font(.bodySecondary).foregroundStyle(Theme.emergency) }

                PrimaryButton(title: viewModel.isSignup ? "Sign up" : "Log in", isLoading: viewModel.isLoading) {
                    Task { await viewModel.submit() }
                }.disabled(!viewModel.canSubmit)

                Button(viewModel.isSignup ? "I already have an account" : "Create an account") { viewModel.isSignup.toggle() }
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
    }

    /// Backend requires `accepted_terms: true` on signup.
    private var termsCheckbox: some View {
        Button { viewModel.acceptedTerms.toggle() } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: viewModel.acceptedTerms ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22)).foregroundStyle(viewModel.acceptedTerms ? Theme.primary : Theme.textSecondary)
                Text("I accept the Terms of Service and Privacy Policy")
                    .font(.bodySecondary).foregroundStyle(Theme.textPrimary).multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
    }

    private func field(_ title: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        TextField(title, text: text).keyboardType(keyboard).textInputAutocapitalization(.never)
            .padding().background(.white, in: RoundedRectangle(cornerRadius: 14))
    }
}
