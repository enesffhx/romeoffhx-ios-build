import SwiftUI

@main
struct ROMEOFFHXApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onAppear {
                    appState.refreshStatus()
                }
        }
    }
}
