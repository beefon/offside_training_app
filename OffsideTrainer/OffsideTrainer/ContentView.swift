import SwiftUI

struct ContentView: View {
    @StateObject private var app: AppModel
    @StateObject private var offside: OffsideGame

    init() {
        let app = AppModel()
        _app = StateObject(wrappedValue: app)
        _offside = StateObject(wrappedValue: OffsideGame(scenarios: app.data.offside.scenarios))
    }

    var body: some View {
        TabView {
            OffsideTrainerView()
                .tabItem {
                    Label(app.lang == "ru" ? "Офсайд" : "Offside", systemImage: "flag.fill")
                }
            RulesView()
                .tabItem {
                    Label(app.lang == "ru" ? "Правила" : "Rules", systemImage: "book.fill")
                }
        }
        .environmentObject(app)
        .environmentObject(offside)
    }
}

#Preview {
    ContentView()
}
