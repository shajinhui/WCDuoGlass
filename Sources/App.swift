import SwiftUI

@main
struct WCDuoGlassApp: App {
    @StateObject private var model = AppModel()
    @State private var isUnlocked = false

    var body: some Scene {
        WindowGroup {
            if isUnlocked {
                ContentView(model: model) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        isUnlocked = false
                    }
                }
            } else {
                KinshipLockView {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        isUnlocked = true
                    }
                }
            }
        }
    }
}
