import SwiftUI

@main
struct GymInHandsApp: App {
    @State private var store = PlanStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
        }
    }
}
