import SwiftUI
import SwiftData
import TipKit

@main
struct NianNianApp: App {
    private let container: ModelContainer

    init() {
        if UserDefaults.standard.bool(forKey: "resetTipsOnLaunch") {
            try? Tips.resetDatastore()
            UserDefaults.standard.set(false, forKey: "resetTipsOnLaunch")
        }
        DemoSeed.prepareTips()
        try? Tips.configure([.displayFrequency(.immediate)])
        container = try! ModelContainer(for: Account.self, Person.self, Interaction.self)
        DemoSeed.run(in: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    @AppStorage("currentUser") private var currentUser = ""

    var body: some View {
        if currentUser.isEmpty {
            AuthView()
        } else {
            MainTabView(owner: currentUser)
        }
    }
}

struct MainTabView: View {
    let owner: String

    var body: some View {
        TabView {
            Tab("今天", systemImage: "sun.max") { TodayView(owner: owner) }
            Tab("名單", systemImage: "person.2") { PeopleView(owner: owner) }
            Tab("回顧", systemImage: "chart.bar") { StatsView(owner: owner) }
            Tab("設定", systemImage: "gearshape") { SettingsView() }
        }
        .tint(.indigo)
    }
}
