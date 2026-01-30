import Foundation
import Supabase
import SwiftUI

// MARK: - User Model

struct AppUser: Codable, Equatable {
    let id: UUID
    let email: String
    let createdAt: Date?

    var idString: String { id.uuidString }

    init(id: UUID, email: String, createdAt: Date? = nil) {
        self.id = id
        self.email = email
        self.createdAt = createdAt
    }

    init(idString: String, email: String, createdAt: Date? = nil) {
        self.id = UUID(uuidString: idString) ?? UUID()
        self.email = email
        self.createdAt = createdAt
    }

    init(from supabaseUser: User) {
        self.id = supabaseUser.id
        self.email = supabaseUser.email ?? ""
        self.createdAt = supabaseUser.createdAt
    }
}

// MARK: - Auth Error

enum AuthError: LocalizedError {
    case notConfigured
    case invalidCredentials
    case emailNotConfirmed
    case userNotFound
    case networkError(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Supabase is not configured. Please add your project URL and API key in Settings."
        case .invalidCredentials:
            return "Invalid email or password."
        case .emailNotConfirmed:
            return "Please confirm your email address before signing in."
        case .userNotFound:
            return "No account found with this email."
        case .networkError(let message):
            return "Network error: \(message)"
        case .unknown(let message):
            return message
        }
    }
}

// MARK: - Auth Service

@MainActor
class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published var currentUser: AppUser?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var authError: AuthError?
    @Published private(set) var isConfigured = false

    private(set) var client: SupabaseClient?
    private var authClient: AuthClient?

    // Supabase configuration keys
    private let supabaseURLKey = "supabase_url"
    private let supabaseAnonKeyKey = "supabase_anon_key"

    private init() {
        loadConfiguration()
        Task {
            await checkSession()
        }
    }

    // MARK: - Configuration

    var supabaseURL: String {
        get { UserDefaults.standard.string(forKey: supabaseURLKey) ?? "" }
        set {
            UserDefaults.standard.set(newValue, forKey: supabaseURLKey)
            loadConfiguration()
        }
    }

    var supabaseAnonKey: String {
        get { KeychainService.shared.getValue(forKey: "supabase_anon_key") ?? "" }
        set {
            _ = KeychainService.shared.setValue(newValue, forKey: "supabase_anon_key")
            loadConfiguration()
        }
    }

    private func loadConfiguration() {
        let url = supabaseURL
        let key = supabaseAnonKey

        guard !url.isEmpty, !key.isEmpty, let supabaseURL = URL(string: url) else {
            client = nil
            authClient = nil
            isConfigured = false
            return
        }

        // Create full Supabase client
        client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: key
        )

        // Also keep auth client for backwards compatibility
        authClient = AuthClient(
            url: supabaseURL.appendingPathComponent("auth/v1"),
            headers: [
                "apikey": key,
                "Authorization": "Bearer \(key)"
            ],
            localStorage: SupabaseLocalStorage()
        )
        isConfigured = true
    }

    // MARK: - Session Management

    func checkSession() async {
        guard let client = authClient else {
            // No client configured, use default database
            DatabaseService.shared.switchUser(nil)
            return
        }

        do {
            let session = try await client.session
            currentUser = AppUser(from: session.user)
            isAuthenticated = true
            // Switch to user-specific database
            DatabaseService.shared.switchUser(currentUser?.idString)
        } catch {
            currentUser = nil
            isAuthenticated = false
            // Switch to default database
            DatabaseService.shared.switchUser(nil)
        }
    }

    // MARK: - Sign Up

    func signUp(email: String, password: String) async throws {
        guard let client = authClient else {
            throw AuthError.notConfigured
        }

        isLoading = true
        authError = nil

        do {
            let response = try await client.signUp(email: email, password: password)

            currentUser = AppUser(from: response.user)
            // Note: User may need to confirm email before isAuthenticated becomes true
            if response.session != nil {
                isAuthenticated = true
                // Switch to user-specific database
                DatabaseService.shared.switchUser(currentUser?.idString)
            }

            isLoading = false
        } catch let error as AuthError {
            isLoading = false
            authError = error
            throw error
        } catch {
            isLoading = false
            let authErr = mapError(error)
            authError = authErr
            throw authErr
        }
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async throws {
        guard let client = authClient else {
            throw AuthError.notConfigured
        }

        isLoading = true
        authError = nil

        do {
            let session = try await client.signIn(email: email, password: password)
            currentUser = AppUser(from: session.user)
            isAuthenticated = true
            // Switch to user-specific database
            DatabaseService.shared.switchUser(currentUser?.idString)
            isLoading = false
        } catch let error as AuthError {
            isLoading = false
            authError = error
            throw error
        } catch {
            isLoading = false
            let authErr = mapError(error)
            authError = authErr
            throw authErr
        }
    }

    // MARK: - Sign Out

    func signOut() async {
        guard let client = authClient else { return }

        do {
            try await client.signOut()
        } catch {
            print("Sign out error: \(error)")
        }

        currentUser = nil
        isAuthenticated = false
        // Switch back to default database
        DatabaseService.shared.switchUser(nil)
    }

    // MARK: - Password Reset

    func resetPassword(email: String) async throws {
        guard let client = authClient else {
            throw AuthError.notConfigured
        }

        isLoading = true
        authError = nil

        do {
            try await client.resetPasswordForEmail(email)
            isLoading = false
        } catch {
            isLoading = false
            let authErr = mapError(error)
            authError = authErr
            throw authErr
        }
    }

    // MARK: - Error Mapping

    private func mapError(_ error: Error) -> AuthError {
        let message = error.localizedDescription.lowercased()

        if message.contains("invalid login credentials") || message.contains("invalid password") {
            return .invalidCredentials
        } else if message.contains("email not confirmed") {
            return .emailNotConfirmed
        } else if message.contains("user not found") {
            return .userNotFound
        } else if message.contains("network") || message.contains("connection") {
            return .networkError(error.localizedDescription)
        }

        return .unknown(error.localizedDescription)
    }
}

// MARK: - Local Storage for Supabase

class SupabaseLocalStorage: AuthLocalStorage {
    private let defaults = UserDefaults.standard
    private let storageKey = "supabase.auth.session"

    func store(key: String, value: Data) throws {
        defaults.set(value, forKey: "\(storageKey).\(key)")
    }

    func retrieve(key: String) throws -> Data? {
        defaults.data(forKey: "\(storageKey).\(key)")
    }

    func remove(key: String) throws {
        defaults.removeObject(forKey: "\(storageKey).\(key)")
    }
}

// MARK: - Keychain Extension for Supabase Key

extension KeychainService {
    func getValue(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.rmlab.roadmap",
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }

        return value
    }

    func setValue(_ value: String, forKey key: String) -> Bool {
        // Delete existing
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.rmlab.roadmap",
            kSecAttrAccount as String: key
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        // Add new
        guard let data = value.data(using: .utf8) else { return false }

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.rmlab.roadmap",
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        return status == errSecSuccess
    }
}
