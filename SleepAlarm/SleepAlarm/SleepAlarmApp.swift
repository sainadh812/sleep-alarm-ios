import SwiftUI

@main
struct SleepAlarmApp: App {
    @StateObject private var monitor = SleepMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
        }
    }
}
