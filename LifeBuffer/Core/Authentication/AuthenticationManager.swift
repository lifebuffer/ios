import Foundation
import AuthenticationServices
import Security
import CryptoKit
import SwiftUI
import Combine

struct OAuthConfig {
    let baseURL: String
    let clientId: String
    let redirectURI = "lifebuffer://auth/callback"
    let scopes = ["*"]
    let authorizationEndpoint = "/oauth/authorize"
    let tokenEndpoint = "/oauth/token"
}

struct TokenResponse: Codable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
    }
}

class AuthenticationManager: NSObject, ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var authSession: ASWebAuthenticationSession?
    private var codeVerifier: String?
    private var codeChallenge: String?
    private var syncEngine: SyncEngine?

    override init() {
        super.init()
        checkAuthenticationStatus()
    }

    func setSyncEngine(_ syncEngine: SyncEngine) {
        print("AuthManager: Setting sync engine")
        self.syncEngine = syncEngine

        // If we're already authenticated, trigger initial data fetch now
        if isAuthenticated {
            print("AuthManager: Already authenticated, triggering initial data fetch")
            Task {
                await syncEngine.performInitialDataFetch()
            }
        }
    }

    var config: OAuthConfig {
        let serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://api.lifebuffer.com"
        let clientId = UserDefaults.standard.string(forKey: "clientId") ?? "01996c08-ef96-7150-818a-7ec2fe43b4a4"
        return OAuthConfig(baseURL: serverURL, clientId: clientId)
    }

    func authenticate() {
        isLoading = true
        errorMessage = nil

        // Generate PKCE parameters
        codeVerifier = generateCodeVerifier()
        codeChallenge = generateCodeChallenge(from: codeVerifier!)

        let authURL = buildAuthorizationURL()

        authSession = ASWebAuthenticationSession(url: authURL, callbackURLScheme: "lifebuffer") { [weak self] callbackURL, error in
            guard let self = self else { return }

            if let error = error {
                self.handleAuthenticationError(error)
                return
            }

            guard let callbackURL = callbackURL,
                  let code = self.extractAuthorizationCode(from: callbackURL) else {
                self.errorMessage = "Failed to extract authorization code"
                self.isLoading = false
                return
            }

            Task {
                await self.exchangeCodeForToken(code)
            }
        }

        authSession?.presentationContextProvider = self
        authSession?.prefersEphemeralWebBrowserSession = false
        authSession?.start()
    }

    private func buildAuthorizationURL() -> URL {
        var components = URLComponents(string: config.baseURL + config.authorizationEndpoint)!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: config.clientId),
            URLQueryItem(name: "redirect_uri", value: config.redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: config.scopes.joined(separator: " ")),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]
        return components.url!
    }

    private func extractAuthorizationCode(from url: URL) -> String? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        return components?.queryItems?.first(where: { $0.name == "code" })?.value
    }

    private func exchangeCodeForToken(_ code: String) async {
        let url = URL(string: config.baseURL + config.tokenEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let parameters = [
            "grant_type": "authorization_code",
            "client_id": config.clientId,
            "redirect_uri": config.redirectURI,
            "code": code,
            "code_verifier": codeVerifier ?? ""
        ]

        let bodyString = parameters.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        request.httpBody = bodyString.data(using: .utf8)

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
            await saveTokens(tokenResponse)
            await MainActor.run {
                self.isAuthenticated = true
                self.isLoading = false
            }
            await fetchUserProfile()

            // Trigger initial data fetch after successful authentication
            if let syncEngine = self.syncEngine {
                await syncEngine.performInitialDataFetch()
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to exchange code for token: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }

    private func saveTokens(_ response: TokenResponse) async {
        KeychainHelper.save("accessToken", response.accessToken)
        if let refreshToken = response.refreshToken {
            KeychainHelper.save("refreshToken", refreshToken)
        }
        let expirationDate = Date().addingTimeInterval(TimeInterval(response.expiresIn))
        UserDefaults.standard.set(expirationDate, forKey: "tokenExpirationDate")
    }

    func refreshToken() async throws {
        guard let refreshToken = KeychainHelper.load("refreshToken") else {
            throw AuthError.noRefreshToken
        }

        let url = URL(string: config.baseURL + config.tokenEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let parameters = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": config.clientId
        ]

        let bodyString = parameters.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
        request.httpBody = bodyString.data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        await saveTokens(tokenResponse)
    }

    private func fetchUserProfile() async {
        print("Starting to fetch user profile...")
        do {
            let userDTO = try await APIClient.shared.fetchUserProfile()
            print("User profile fetched successfully: \(userDTO.name), \(userDTO.email)")
            await MainActor.run {
                self.currentUser = User(name: userDTO.name, email: userDTO.email)
                self.errorMessage = nil // Clear any previous errors
            }
        } catch {
            print("Failed to fetch user profile: \(error)")
            await MainActor.run {
                self.errorMessage = "Failed to fetch user profile: \(error.localizedDescription)"
            }
        }
    }

    func refreshUserProfile() async {
        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }
        await fetchUserProfile()
        await MainActor.run {
            self.isLoading = false
        }
    }

    func signOut() {
        KeychainHelper.delete("accessToken")
        KeychainHelper.delete("refreshToken")
        UserDefaults.standard.removeObject(forKey: "tokenExpirationDate")
        isAuthenticated = false
        currentUser = nil
    }

    private func checkAuthenticationStatus() {
        if let accessToken = KeychainHelper.load("accessToken"),
           let expirationDate = UserDefaults.standard.object(forKey: "tokenExpirationDate") as? Date,
           expirationDate > Date() {
            print("Found valid token: \(accessToken.prefix(10))...")
            isAuthenticated = true
            Task {
                await fetchUserProfile()

                // Trigger initial data fetch when app starts with valid token
                if let syncEngine = self.syncEngine {
                    await syncEngine.performInitialDataFetch()
                }
            }
        } else {
            print("No valid token found")
            isAuthenticated = false
        }
    }

    private func handleAuthenticationError(_ error: Error) {
        if let authError = error as? ASWebAuthenticationSessionError {
            switch authError.code {
            case .canceledLogin:
                errorMessage = "Authentication canceled"
            default:
                errorMessage = "Authentication failed: \(authError.localizedDescription)"
            }
        } else {
            errorMessage = "Authentication failed: \(error.localizedDescription)"
        }
        isLoading = false
    }

    // PKCE Helper Methods
    private func generateCodeVerifier() -> String {
        var buffer = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, buffer.count, &buffer)
        return Data(buffer).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let data = verifier.data(using: .utf8)!
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .trimmingCharacters(in: .whitespaces)
    }
}

extension AuthenticationManager: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = scenes.first as? UIWindowScene
        let window = windowScene?.windows.first
        return window!
    }
}

enum AuthError: Error {
    case noRefreshToken
    case invalidResponse
    case networkError
}