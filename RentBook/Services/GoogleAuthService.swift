import Foundation
import GoogleSignIn
import Observation
import UIKit

@MainActor
@Observable
final class GoogleAuthService {
    static let driveScopes = [
        "https://www.googleapis.com/auth/drive.file",
        "https://www.googleapis.com/auth/spreadsheets"
    ]

    var isSignedIn: Bool = false
    var userEmail: String = ""
    var userName: String = ""
    var profileImageURL: URL?

    var configuredClientID: String {
        (Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var registeredURLSchemes: [String] {
        guard let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] else {
            return []
        }
        return urlTypes.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
    }

    var isConfiguredForOAuth: Bool {
        let cid = configuredClientID
        guard !cid.isEmpty, cid.contains(".apps.googleusercontent.com") else { return false }
        let expectedScheme = Self.reversedClientID(from: cid)
        return registeredURLSchemes.contains { $0.caseInsensitiveCompare(expectedScheme) == .orderedSame }
    }

    static func reversedClientID(from clientID: String) -> String {
        let stripped = clientID.replacingOccurrences(of: ".apps.googleusercontent.com", with: "")
        return "com.googleusercontent.apps.\(stripped)"
    }

    enum AuthError: LocalizedError {
        case missingOAuthConfig
        case noPresentingWindow
        case cancelled
        case failed(String)

        var errorDescription: String? {
            switch self {
            case .missingOAuthConfig:
                return "Add your free iOS Google OAuth Client ID and reversed URL scheme in Config.xcconfig (from your personal @gmail.com at console.cloud.google.com) before signing in."
            case .noPresentingWindow:
                return "Unable to find an active iPhone window to open Gmail Sign-In."
            case .cancelled:
                return "Gmail sign-in was cancelled."
            case .failed(let msg):
                return msg
            }
        }
    }

    func handleURL(_ url: URL) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }

    func restoreSessionIfPossible() async -> Bool {
        guard isConfiguredForOAuth else { return false }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: configuredClientID)
        guard GIDSignIn.sharedInstance.hasPreviousSignIn() else { return false }

        return await withCheckedContinuation { continuation in
            GIDSignIn.sharedInstance.restorePreviousSignIn { [weak self] user, _ in
                Task { @MainActor in
                    guard let self else {
                        continuation.resume(returning: false)
                        return
                    }
                    if let user {
                        self.applyUser(user)
                        continuation.resume(returning: true)
                    } else {
                        self.clearState()
                        continuation.resume(returning: false)
                    }
                }
            }
        }
    }

    func signIn() async throws -> (user: GIDGoogleUser, switchedAccount: Bool) {
        guard isConfiguredForOAuth else {
            throw AuthError.missingOAuthConfig
        }
        guard let rootVC = topViewController() else {
            throw AuthError.noPresentingWindow
        }

        let prevEmail = userEmail
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: configuredClientID)

        let signedUser: GIDGoogleUser = try await withCheckedThrowingContinuation { continuation in
            GIDSignIn.sharedInstance.signIn(
                withPresenting: rootVC,
                hint: nil,
                additionalScopes: Self.driveScopes
            ) { result, error in
                if let error = error as NSError? {
                    if error.domain == kGIDSignInErrorDomain, error.code == GIDSignInError.canceled.rawValue {
                        continuation.resume(throwing: AuthError.cancelled)
                    } else {
                        continuation.resume(throwing: AuthError.failed(error.localizedDescription))
                    }
                    return
                }
                guard let user = result?.user else {
                    continuation.resume(throwing: AuthError.failed("Google did not return a user session."))
                    return
                }
                continuation.resume(returning: user)
            }
        }

        // Ensure Drive + Sheets scopes were granted
        let granted = Set(signedUser.grantedScopes ?? [])
        let missingScopes = Self.driveScopes.filter { !granted.contains($0) }
        let finalUser: GIDGoogleUser
        if !missingScopes.isEmpty {
            finalUser = try await withCheckedThrowingContinuation { continuation in
                signedUser.addScopes(missingScopes, presenting: rootVC) { result, error in
                    if let error {
                        continuation.resume(throwing: AuthError.failed(error.localizedDescription))
                        return
                    }
                    guard let u = result?.user else {
                        continuation.resume(throwing: AuthError.failed("Drive & Sheets permissions are required to back up your data."))
                        return
                    }
                    continuation.resume(returning: u)
                }
            }
        } else {
            finalUser = signedUser
        }

        applyUser(finalUser)
        let switched = !prevEmail.isEmpty && !userEmail.isEmpty && prevEmail.caseInsensitiveCompare(userEmail) != .orderedSame
        return (finalUser, switched)
    }

    func validAccessToken() async throws -> String {
        guard let current = GIDSignIn.sharedInstance.currentUser else {
            throw AuthError.failed("Please sign in with your personal Gmail first.")
        }
        let refreshed: GIDGoogleUser = try await withCheckedThrowingContinuation { continuation in
            current.refreshTokensIfNeeded { user, error in
                if let error {
                    continuation.resume(throwing: AuthError.failed(error.localizedDescription))
                    return
                }
                guard let u = user else {
                    continuation.resume(throwing: AuthError.failed("Session expired. Please sign in with Gmail again."))
                    return
                }
                continuation.resume(returning: u)
            }
        }
        applyUser(refreshed)
        return refreshed.accessToken.tokenString
    }

    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        clearState()
    }

    private func applyUser(_ user: GIDGoogleUser) {
        isSignedIn = true
        userEmail = user.profile?.email ?? ""
        userName = user.profile?.name ?? userEmail
        profileImageURL = user.profile?.imageURL(withDimension: 120)
    }

    private func clearState() {
        isSignedIn = false
        userEmail = ""
        userName = ""
        profileImageURL = nil
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
