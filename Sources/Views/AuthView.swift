import SwiftUI

// MARK: - Auth Container View

struct AuthView: View {
    @ObservedObject var authService = AuthService.shared
    @State private var showSignUp = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            // Background - native macOS gradient
            LinearGradient(
                colors: [Theme.background, Theme.backgroundGradientEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Settings button (top right)
                HStack {
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                    .buttonStyle(.bordered)
                    .padding()
                }

                Spacer()

                // Auth card
                VStack(spacing: 32) {
                    // Logo and title
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.accentColor.opacity(0.15))
                                .frame(width: 80, height: 80)

                            Image(systemName: "map.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(.tint)
                        }

                        VStack(spacing: 4) {
                            Text("Product Roadmap Platform")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(.primary)

                            Text(showSignUp ? "Create your account" : "Sign in to continue")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                        }
                    }

                    // Configuration warning
                    if !authService.isConfigured {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Supabase not configured")
                                .font(.system(size: 13))
                                .foregroundColor(.orange)
                            Button("Configure") {
                                showSettings = true
                            }
                            .font(.system(size: 13, weight: .medium))
                            .buttonStyle(.link)
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.orange.opacity(0.1))
                        )
                    }

                    // Auth form
                    if showSignUp {
                        SignUpForm(onSwitch: { showSignUp = false })
                    } else {
                        SignInForm(onSwitch: { showSignUp = true })
                    }
                }
                .padding(40)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)
                .frame(maxWidth: 420)

                Spacer()

                // Footer
                HStack(spacing: 4) {
                    Text("by")
                        .foregroundStyle(.tertiary)
                    Text("RoutineChaos")
                        .foregroundStyle(.secondary)
                        .fontWeight(.medium)
                }
                .font(.system(size: 12))
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showSettings) {
            SupabaseSettingsView()
        }
    }
}

// MARK: - Sign In Form

struct SignInForm: View {
    @ObservedObject var authService = AuthService.shared
    @State private var email = ""
    @State private var password = ""
    @State private var showForgotPassword = false
    @State private var errorMessage: String?
    @FocusState private var focusedField: Field?

    enum Field {
        case email, password
    }

    var onSwitch: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            // Email field
            VStack(alignment: .leading, spacing: 6) {
                Text("Email")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textSecondary)

                TextField("you@example.com", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.emailAddress)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
            }

            // Password field
            VStack(alignment: .leading, spacing: 6) {
                Text("Password")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textSecondary)

                SecureField("Enter your password", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .password)
            }

            // Error message
            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.red)
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red.opacity(0.1))
                )
            }

            // Sign in button
            Button {
                signIn()
            } label: {
                if authService.isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("Sign In")
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(!isValid || authService.isLoading)

            // Forgot password
            Button {
                showForgotPassword = true
            } label: {
                Text("Forgot password?")
                    .font(.system(size: 13))
            }
            .buttonStyle(.link)

            Divider()
                .padding(.vertical, 8)

            // Switch to sign up
            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                Button {
                    onSwitch()
                } label: {
                    Text("Sign Up")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.link)
            }
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                focusedField = .email
            }
        }
    }

    private var isValid: Bool {
        !email.isEmpty && email.contains("@") && password.count >= 6
    }

    private func signIn() {
        errorMessage = nil
        Task {
            do {
                try await authService.signIn(email: email, password: password)
            } catch let error as AuthError {
                errorMessage = error.errorDescription
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Sign Up Form

struct SignUpForm: View {
    @ObservedObject var authService = AuthService.shared
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?
    @State private var showSuccess = false
    @FocusState private var focusedField: Field?

    enum Field {
        case email, password, confirmPassword
    }

    var onSwitch: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            // Email field
            VStack(alignment: .leading, spacing: 6) {
                Text("Email")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textSecondary)

                TextField("you@example.com", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.emailAddress)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
            }

            // Password field
            VStack(alignment: .leading, spacing: 6) {
                Text("Password")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textSecondary)

                SecureField("At least 6 characters", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .password)
            }

            // Confirm password field
            VStack(alignment: .leading, spacing: 6) {
                Text("Confirm Password")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textSecondary)

                SecureField("Confirm your password", text: $confirmPassword)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .confirmPassword)
            }

            // Password mismatch warning
            if !confirmPassword.isEmpty && password != confirmPassword {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.orange)
                    Text("Passwords do not match")
                        .font(.system(size: 13))
                        .foregroundColor(.orange)
                }
            }

            // Error message
            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.red)
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red.opacity(0.1))
                )
            }

            // Success message
            if showSuccess {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Check your email to confirm your account")
                        .font(.system(size: 13))
                        .foregroundColor(.green)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.green.opacity(0.1))
                )
            }

            // Sign up button
            Button {
                signUp()
            } label: {
                if authService.isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("Create Account")
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(!isValid || authService.isLoading)

            Divider()
                .padding(.vertical, 8)

            // Switch to sign in
            HStack(spacing: 4) {
                Text("Already have an account?")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                Button {
                    onSwitch()
                } label: {
                    Text("Sign In")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.link)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                focusedField = .email
            }
        }
    }

    private var isValid: Bool {
        !email.isEmpty && email.contains("@") && password.count >= 6 && password == confirmPassword
    }

    private func signUp() {
        errorMessage = nil
        showSuccess = false

        Task {
            do {
                try await authService.signUp(email: email, password: password)
                showSuccess = true
            } catch let error as AuthError {
                errorMessage = error.errorDescription
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Forgot Password View

struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var authService = AuthService.shared
    @State private var email = ""
    @State private var errorMessage: String?
    @State private var showSuccess = false

    var body: some View {
        VStack(spacing: 24) {
            // Header
            HStack {
                Text("Reset Password")
                    .font(.headline)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                Text("Enter your email address and we'll send you a link to reset your password.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                TextField("Email", text: $email)
                    .textFieldStyle(.roundedBorder)

                if let error = errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                }

                if showSuccess {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Password reset email sent!")
                            .foregroundColor(.green)
                    }
                    .font(.system(size: 13))
                }
            }

            Spacer()

            Button {
                resetPassword()
            } label: {
                Text("Send Reset Link")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(email.isEmpty || !email.contains("@") || authService.isLoading)
        }
        .padding()
        .frame(width: 360, height: 280)
    }

    private func resetPassword() {
        errorMessage = nil
        showSuccess = false

        Task {
            do {
                try await authService.resetPassword(email: email)
                showSuccess = true
            } catch let error as AuthError {
                errorMessage = error.errorDescription
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Supabase Settings View

struct SupabaseSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var authService = AuthService.shared
    @State private var url: String = ""
    @State private var anonKey: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Supabase Configuration")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Instructions
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Setup Instructions")
                            .font(.system(size: 14, weight: .semibold))

                        Text("1. Create a free project at supabase.com\n2. Go to Settings > API\n3. Copy your Project URL and anon/public key")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))

                    // Project URL
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Project URL")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)

                        TextField("https://xxxxx.supabase.co", text: $url)
                            .textFieldStyle(.roundedBorder)
                    }

                    // Anon Key
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Anon / Public Key")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)

                        SecureField("eyJhbGciOiJIUzI1NiIs...", text: $anonKey)
                            .textFieldStyle(.roundedBorder)
                    }

                    // Status
                    HStack {
                        Circle()
                            .fill(authService.isConfigured ? Color.green : Color.red)
                            .frame(width: 8, height: 8)

                        Text(authService.isConfigured ? "Configured" : "Not configured")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }

                    // Save button
                    Button {
                        saveConfiguration()
                    } label: {
                        Text("Save Configuration")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                    .disabled(url.isEmpty || anonKey.isEmpty)
                }
                .padding()
            }
        }
        .frame(width: 450, height: 450)
        .onAppear {
            url = authService.supabaseURL
            anonKey = authService.supabaseAnonKey
        }
    }

    private func saveConfiguration() {
        authService.supabaseURL = url
        authService.supabaseAnonKey = anonKey
        ToastManager.shared.showSuccess("Configuration saved")
    }
}

// MARK: - Text Field Style

struct AuthTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(NSColor.textBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
    }
}

#Preview {
    AuthView()
}
