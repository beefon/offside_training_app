import SwiftUI

struct ContentView: View {
    @StateObject private var app: AppModel
    @StateObject private var offside: OffsideGame
    @StateObject private var signals: SignalsGame

    init() {
        let app = AppModel()
        _app = StateObject(wrappedValue: app)
        _offside = StateObject(wrappedValue: OffsideGame(scenarios: app.data.offside.scenarios))
        _signals = StateObject(wrappedValue: SignalsGame(questions: app.data.signals.questions))
    }

    var body: some View {
        TabView {
            OffsideTrainerView()
                .tabItem {
                    Label(app.lang == "ru" ? "Офсайд" : "Offside", systemImage: "flag.fill")
                }
            SignalsQuizView()
                .tabItem {
                    Label(app.lang == "ru" ? "Сигналы" : "Signals", systemImage: "flag.2.crossed.fill")
                }
            RulesView()
                .tabItem {
                    Label(app.lang == "ru" ? "Правила" : "Rules", systemImage: "book.fill")
                }
        }
        .environmentObject(app)
        .environmentObject(offside)
        .environmentObject(signals)
    }
}

#Preview {
    ContentView()
}
