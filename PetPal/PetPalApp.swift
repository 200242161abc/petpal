import SwiftUI

@main
struct PetPalApp: App {

    init() {
        // 灵动岛按钮 -> App 进程内的真实状态变更
        PetInterop.feed = {
            PetStore.shared.feed()
        }
        PetInterop.play = {
            PetStore.shared.play()
        }
        PetInterop.refresh = {
            LiveActivityManager.shared.sync(force: true)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}
