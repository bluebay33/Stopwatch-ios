import SwiftUI

@main
struct VolumeStopwatchApp: App {
    // 尽早创建，以便启动时就开始监听交易变化（Transaction.updates）。
    @StateObject private var store = PurchaseStore()

    var body: some Scene {
        WindowGroup {
            StopwatchView()
                .environmentObject(store)
        }
    }
}
