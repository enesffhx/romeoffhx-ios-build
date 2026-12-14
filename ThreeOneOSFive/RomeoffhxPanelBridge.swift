import Foundation
import SwiftUI

struct RomeoffhxFeatureItem: Codable, Identifiable {
    let id: String
    let title: String
    let enabled: Bool
    let download_url: String?
    let version: String?
    let sha256: String?
}

struct RomeoffhxNoticePayload: Codable {
    let id: String?
    let title: String?
    let message: String?
    let repeat_on_login: Bool?
}

struct RomeoffhxUpdatePayload: Codable {
    let latest_version: String?
    let min_version: String?
    let force_update: Bool?
    let changelog: String?
    let download_url: String?
}

struct RomeoffhxMaintenancePayload: Codable {
    let enabled: Bool?
    let message: String?
}

struct RomeoffhxPanelResponse: Codable {
    let ok: Bool?
    let valid_key: Bool?
    let expires_at: String?
    let message: String?
    let maintenance: RomeoffhxMaintenancePayload?
    let notice: RomeoffhxNoticePayload?
    let update: RomeoffhxUpdatePayload?
    let features: [RomeoffhxFeatureItem]?
    let aim_bundle: String?
    let esp_bundle: String?
}

@MainActor
final class RomeoffhxPanelBridge: ObservableObject {
    static let shared = RomeoffhxPanelBridge()

    @Published var userKey: String = UserDefaults.standard.string(forKey: "romeoffhx_user_key") ?? "" {
        didSet { UserDefaults.standard.set(userKey, forKey: "romeoffhx_user_key") }
    }
    @Published var isAuthenticated: Bool = UserDefaults.standard.bool(forKey: "romeoffhx_authed") {
        didSet { UserDefaults.standard.set(isAuthenticated, forKey: "romeoffhx_authed") }
    }
    @Published var isLoading: Bool = false
    @Published var authMessage: String = ""
    @Published var maintenanceActive: Bool = false
    @Published var maintenanceMessage: String = "Sistem bakimda, lutfen bekleyiniz."
    @Published var activeNotice: RomeoffhxNoticePayload?
    @Published var updateInfo: RomeoffhxUpdatePayload?
    @Published var features: [RomeoffhxFeatureItem] = []
    @Published var lastSyncText: String = "Henuz senkronize edilmedi"
    @Published var downloadedFiles: [String: URL] = [:]

    private let baseURL = "http://romeoffhx.xyz/api/v1/status.php"
    private var pollTimer: Timer?

    private var deviceId: String {
        if let saved = UserDefaults.standard.string(forKey: "romeoffhx_device_id"), !saved.isEmpty {
            return saved
        }
        let generated = UUID().uuidString
        UserDefaults.standard.set(generated, forKey: "romeoffhx_device_id")
        return generated
    }

    func startAutoSync(every seconds: TimeInterval = 8.0) {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.syncPanel(verifyKey: false)
            }
        }
    }

    func loginWithKey(_ rawKey: String) async {
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            authMessage = "Lutfen gecerli bir kullanici key girin."
            isAuthenticated = false
            return
        }
        userKey = trimmed
        await syncPanel(verifyKey: true)
    }

    func logoutKey() {
        isAuthenticated = false
        authMessage = "Oturum kapatildi."
    }

    func syncPanel(verifyKey: Bool) async {
        var comps = URLComponents(string: baseURL)
        var items: [URLQueryItem] = [
            URLQueryItem(name: "device_id", value: deviceId),
            URLQueryItem(name: "app", value: "ROMEOFFHX")
        ]
        if !userKey.isEmpty {
            items.append(URLQueryItem(name: "key", value: userKey))
        }
        if verifyKey {
            items.append(URLQueryItem(name: "action", value: "verify_key"))
        }
        comps?.queryItems = items
        guard let url = comps?.url else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            var req = URLRequest(url: url)
            req.timeoutInterval = 12
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder().decode(RomeoffhxPanelResponse.self, from: data)

            let keyOk = decoded.valid_key ?? decoded.ok ?? !userKey.isEmpty
            if verifyKey {
                isAuthenticated = keyOk
                authMessage = decoded.message ?? (keyOk ? "ROMEOFFHX key dogrulandi." : "Gecersiz veya suresi dolmus key.")
            } else if decoded.valid_key == false {
                isAuthenticated = false
                authMessage = decoded.message ?? "Key authorization revoked."
            }

            maintenanceActive = decoded.maintenance?.enabled ?? false
            if let mMsg = decoded.maintenance?.message, !mMsg.isEmpty {
                maintenanceMessage = mMsg
            }

            if let n = decoded.notice, let nid = n.id, !nid.isEmpty {
                let seenKey = "romeoffhx_seen_notice_" + nid
                let alreadySeen = UserDefaults.standard.bool(forKey: seenKey)
                if (n.repeat_on_login == true) || !alreadySeen {
                    activeNotice = n
                    UserDefaults.standard.set(true, forKey: seenKey)
                }
            }

            updateInfo = decoded.update

            if let list = decoded.features {
                features = list
            } else {
                var fallback: [RomeoffhxFeatureItem] = []
                if let aim = decoded.aim_bundle, !aim.isEmpty {
                    fallback.append(RomeoffhxFeatureItem(id: "aim", title: "AIM Bundle", enabled: true, download_url: aim, version: decoded.update?.latest_version, sha256: nil))
                }
                if let esp = decoded.esp_bundle, !esp.isEmpty {
                    fallback.append(RomeoffhxFeatureItem(id: "esp", title: "ESP Bundle", enabled: true, download_url: esp, version: decoded.update?.latest_version, sha256: nil))
                }
                if !fallback.isEmpty { features = fallback }
            }

            let df = DateFormatter()
            df.dateFormat = "HH:mm:ss"
            lastSyncText = "Son guncelleme: " + df.string(from: Date())
        } catch {
            authMessage = "Panel connection error: " + error.localizedDescription
        }
    }

    func downloadFeature(_ item: RomeoffhxFeatureItem) async {
        guard item.enabled, let rawUrl = item.download_url, let url = URL(string: rawUrl) else { return }
        do {
            let (tempURL, _) = try await URLSession.shared.download(from: url)
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let folder = docs.appendingPathComponent("ROMEOFFHX_Downloads", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let ext = url.pathExtension.isEmpty ? "bin" : url.pathExtension
            let dest = folder.appendingPathComponent("\(item.id).\(ext)")
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.moveItem(at: tempURL, to: dest)
            downloadedFiles[item.id] = dest
        } catch {
            authMessage = "Download error (\(item.title)): " + error.localizedDescription
        }
    }
}

struct RomeoffhxControlOverlayView: View {
    @ObservedObject var bridge = RomeoffhxPanelBridge.shared
    @State private var keyInput: String = RomeoffhxPanelBridge.shared.userKey
    @State private var showOverlay: Bool = true

    var body: some View {
        ZStack {
            if !bridge.isAuthenticated {
                Color.black.opacity(0.92).ignoresSafeArea()
                VStack(spacing: 14) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    Text("ROMEOFFHX")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    Text("Login with User Key")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                    TextField("Enter user key...", text: $keyInput)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(.horizontal)
                    Button {
                        Task { await bridge.loginWithKey(keyInput) }
                    } label: {
                        if bridge.isLoading {
                            ProgressView().frame(maxWidth: .infinity).padding(10)
                        } else {
                            Text("Giris Yap")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(10)
                        }
                    }
                    .background(Color.red)
                    .cornerRadius(10)
                    .padding(.horizontal)

                    if !bridge.authMessage.isEmpty {
                        Text(bridge.authMessage)
                            .font(.caption)
                            .foregroundColor(.yellow)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
            } else if bridge.maintenanceActive {
                Color.black.opacity(0.94).ignoresSafeArea()
                VStack(spacing: 12) {
                    Text("ROMEOFFHX - MAINTENANCE MODE")
                        .font(.headline.bold())
                        .foregroundColor(.orange)
                    Text(bridge.maintenanceMessage)
                        .font(.body)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Button("Durumu Yenile") {
                        Task { await bridge.syncPanel(verifyKey: false) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
            } else if bridge.updateInfo?.force_update == true {
                Color.black.opacity(0.94).ignoresSafeArea()
                VStack(spacing: 12) {
                    Text("ZORUNLU GUNCELLEME")
                        .font(.headline.bold())
                        .foregroundColor(.red)
                    Text(bridge.updateInfo?.changelog ?? "Yeni surum zorunludur.")
                        .font(.body)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    if let dl = bridge.updateInfo?.download_url, let u = URL(string: dl) {
                        Link("Guncellemeyi Indir", destination: u)
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                    }
                }
            } else if showOverlay {
                VStack {
                    Spacer()
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("ROMEOFFHX PANEL")
                                .font(.caption.bold())
                                .foregroundColor(.red)
                            Spacer()
                            Button("Gizle") { showOverlay = false }
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                        Text(bridge.lastSyncText)
                            .font(.caption2)
                            .foregroundColor(.gray)
                        if let n = bridge.activeNotice, let body = n.message, !body.isEmpty {
                            Text("Bildirim: \(body)")
                                .font(.caption)
                                .foregroundColor(.cyan)
                        }
                        ForEach(bridge.features) { feat in
                            HStack {
                                Text("\(feat.title) (\(feat.enabled ? "AKTIF" : "KAPALI"))")
                                    .font(.caption)
                                    .foregroundColor(feat.enabled ? .green : .secondary)
                                Spacer()
                                if feat.enabled, feat.download_url != nil {
                                    Button(bridge.downloadedFiles[feat.id] != nil ? "Indirildi" : "Indir") {
                                        Task { await bridge.downloadFeature(feat) }
                                    }
                                    .font(.caption2)
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.85))
                    .cornerRadius(14)
                    .padding()
                }
            }
        }
        .task {
            await bridge.syncPanel(verifyKey: false)
            bridge.startAutoSync(every: 8.0)
        }
    }
}
