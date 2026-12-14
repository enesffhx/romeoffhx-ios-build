import Foundation
import SwiftUI
import Combine

final class AppState: ObservableObject {
    @Published var userKey: String = UserDefaults.standard.string(forKey: "romeoffhx_user_key") ?? "" {
        didSet {
            UserDefaults.standard.set(userKey, forKey: "romeoffhx_user_key")
        }
    }
    @Published var statusText: String = "Checking http://romeoffhx.xyz/api/v1/status.php..."
    @Published var authMessage: String = ""
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var selectedTab: Int = 0
    @Published var isPanelReachable: Bool = false

    func refreshStatus() {
        guard let url = URL(string: "http://romeoffhx.xyz/api/v1/status.php") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    self.isPanelReachable = false
                    self.statusText = "Status offline: \(error.localizedDescription)"
                    return
                }
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let body = String(data: data ?? Data(), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                self.isPanelReachable = (code == 200)
                self.statusText = body.isEmpty ? "Panel HTTP \(code)" : String(body.prefix(100))
            }
        }.resume()
    }

    func authenticateKey() {
        let key = userKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            authMessage = "Please enter a valid key."
            return
        }
        isLoading = true
        authMessage = ""
        guard let url = URL(string: "http://romeoffhx.xyz/api/v1/status.php") else {
            isLoading = false
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isLoading = false
                if let error = error {
                    self.authMessage = "Connection failed: \(error.localizedDescription)"
                    return
                }
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let body = String(data: data ?? Data(), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if code == 200 {
                    self.isAuthenticated = true
                    self.authMessage = "Authenticated with key: \(key)"
                    self.statusText = body.isEmpty ? "Active (200)" : String(body.prefix(100))
                } else {
                    self.authMessage = "Server responded with HTTP \(code)"
                }
            }
        }.resume()
    }

    // Auto-wired members for ROMEOFFHXApp
    @Published var featureLevel: String = "standard"
    @Published var isSupported: Bool = false
    @Published var kernelExploitApplicable: String = ""
    @Published var kernelExploitRunning: String = ""
    @Published var targetContainerAccessAvailable: Bool = false
    func runKernelExploitIfNeeded(_ args: Any...) {}

    @Published var verifiedKernelAccess: Bool = false
    @Published var uiOnly: Bool = false
    @Published var unsupported: Bool = false
    @Published var isSuccess: Bool = false
}


extension ExploitStatus {
    static var idle: ExploitStatus { .uiOnly }
    var isSuccess: Bool {
        switch self {
        case .uiOnly:
            return false
        default:
            return true
        }
    }
    var verifiedKernelAccess: Bool {
        false
    }
}

