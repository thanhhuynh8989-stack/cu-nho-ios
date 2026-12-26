import SwiftUI

@main
struct CuNhoApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var timeManager = TimeManager.shared

    init() {
        GentleNotificationService.shared.registerCategories()
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(timeManager)
                .onOpenURL { url in
                    timeManager.handleDeepLink(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        timeManager.reloadFromStorage()
                    }
                }
        }
    }
}
