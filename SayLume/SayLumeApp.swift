import SwiftUI

@main
struct SayLumeApp: App {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environment(\.locale, Locale(identifier: language == "中文" ? "zh-Hans" : "en"))
                .preferredColorScheme(.dark)
        }
    }
}
