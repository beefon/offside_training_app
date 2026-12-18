import SwiftUI
import Combine
import UIKit

// MARK: - App-wide model

final class AppModel: ObservableObject {
    let data: AppData
    let lang: String

    init() {
        // Follow the iOS system language: Russian when the device prefers Russian, otherwise English.
        let preferred = Locale.preferredLanguages.first ?? "en"
        self.lang = preferred.lowercased().hasPrefix("ru") ? "ru" : "en"
        guard let url = Bundle.main.url(forResource: "trainer_data", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(AppData.self, from: raw) else {
            fatalError("trainer_data.json missing or invalid")
        }
        self.data = decoded
    }

    func text(_ table: [String: LocalizedText], _ key: String) -> String {
        (table[key] ?? LocalizedText(en: key, ru: key)).value(lang)
    }
}

// MARK: - Haptics

enum Haptics {
    static func kick() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func result(_ correct: Bool) {
        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
    }
}

// MARK: - Offside game

enum OffsidePhase {
    case setup, live, replay, result
}

enum OffsideChoice {
    case offside, no
}

struct OffsideStats {
    var correct = 0
    var missed = 0
    var wrong = 0
    var playOn = 0
    var total = 0

    var correctTotal: Int { correct + playOn }

    var accuracy: Int {
        guard total > 0 else { return 0 }
        return Int((Double(correctTotal) / Double(total) * 100).rounded())
    }
}

final class OffsideGame: ObservableObject {
    let scenarios: [Scenario]

    private static let orderModeKey = "offside_order_mode"

    @Published var index: Int
    @Published var phase: OffsidePhase = .setup
    @Published var animStart: Date?
    @Published var lastChoice: OffsideChoice?
    @Published var lastCorrect = false
    @Published var stats = OffsideStats()
    @Published var randomOrder: Bool

    private var voted = Set<Int>()
    private var replayWork: DispatchWorkItem?
    private var replayKickWork: DispatchWorkItem?
    private var replayToken = 0

    init(scenarios: [Scenario]) {
        self.scenarios = scenarios
        // Default to random order; remember the user's choice across launches.
        let saved = UserDefaults.standard.object(forKey: Self.orderModeKey) as? Bool
        let random = saved ?? true
        self.randomOrder = random
        if random {
            self.index = Int.random(in: 0..<max(scenarios.count, 1))
        } else {
            self.index = 0
        }
        self.phase = .setup
    }

    var scenario: Scenario { scenarios[index] }

    func next() {
        replayWork?.cancel()
        replayToken += 1
        if randomOrder {
            var remaining = (0..<scenarios.count).filter { !voted.contains($0) }
            if remaining.isEmpty {
                // all scenarios voted — start a fresh cycle
                voted.removeAll()
                remaining = Array(0..<scenarios.count)
            }
            let idx = remaining.randomElement() ?? 0
            load(idx)
        } else {
            load((index + 1) % scenarios.count)
        }
    }

    func load(_ idx: Int) {
        guard idx >= 0, idx < scenarios.count else { return }
        replayWork?.cancel()
        replayToken += 1
        index = idx
        phase = .setup
        animStart = nil
        lastChoice = nil
        lastCorrect = false
    }

    func setRandomOrder(_ value: Bool) {
        guard value != randomOrder else { return }
        randomOrder = value
        UserDefaults.standard.set(value, forKey: Self.orderModeKey)
    }

    func start() {
        guard phase == .setup else { return }
        phase = .live
        animStart = Date()
        Haptics.kick()
    }

    func judge(_ choice: OffsideChoice) {
        guard phase == .live else { return }
        let sc = scenario
        let correct = (choice == .offside) == sc.isOffside
        phase = .result
        lastChoice = choice
        lastCorrect = correct
        stats.total += 1
        voted.insert(index)
        if correct {
            if choice == .offside { stats.correct += 1 } else { stats.playOn += 1 }
        } else {
            if sc.isOffside { stats.missed += 1 } else { stats.wrong += 1 }
        }
        Haptics.result(correct)
    }

    func replay() {
        guard phase == .live || phase == .result || phase == .replay else { return }
        replayWork?.cancel()
        replayKickWork?.cancel()
        replayToken += 1
        if phase == .result { phase = .replay }
        // Reset all players to base positions, pause 0.3 s, then replay.
        animStart = Date().addingTimeInterval(0.3)
        let kickWork = DispatchWorkItem { Haptics.kick() }
        replayKickWork = kickWork
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: kickWork)

        if phase == .replay {
            let dur = (scenario.animDur ?? 900) / 1000.0
            let token = replayToken
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                if self.replayToken == token, self.phase == .replay {
                    self.phase = .result
                }
            }
            replayWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + dur, execute: work)
        }
    }

    func progress(at now: Date) -> Double {
        guard let start = animStart else { return 0 }
        let dur = (scenario.animDur ?? 900) / 1000.0
        return max(0, min(1, now.timeIntervalSince(start) / dur))
    }
}

// MARK: - Signals quiz

struct QuizStats {
    var correct = 0
    var wrong = 0
    var total = 0

    var accuracy: Int {
        guard total > 0 else { return 0 }
        return Int((Double(correct) / Double(total) * 100).rounded())
    }
}

final class SignalsGame: ObservableObject {
    let questions: [QuizQuestion]

    @Published var queue: [QuizQuestion] = []
    @Published var index = 0
    @Published var answered = false
    @Published var chosen: Int?
    @Published var order: [Int] = []
    @Published var finished = false
    @Published var stats = QuizStats()

    init(questions: [QuizQuestion]) {
        self.questions = questions
        start()
    }

    var current: QuizQuestion? {
        guard !finished, index < queue.count else { return nil }
        return queue[index]
    }

    func start() {
        queue = questions.shuffled()
        index = 0
        finished = false
        answered = false
        chosen = nil
        stats = QuizStats()
        order = []
        if let first = queue.first {
            order = Array(0..<first.options.count).shuffled()
        }
    }

    func answer(_ displayIndex: Int) {
        guard !answered, let q = current, displayIndex < order.count else { return }
        answered = true
        chosen = displayIndex
        let orig = order[displayIndex]
        let correct = (orig == q.correct)
        stats.total += 1
        if correct {
            stats.correct += 1
        } else {
            stats.wrong += 1
        }
        Haptics.result(correct)
    }

    func isCorrectOption(_ displayIndex: Int) -> Bool {
        guard let q = current, displayIndex < order.count else { return false }
        return order[displayIndex] == q.correct
    }

    func next() {
        guard answered, !finished else { return }
        if index + 1 >= queue.count {
            finished = true
            return
        }
        index += 1
        answered = false
        chosen = nil
        if let q = current {
            order = Array(0..<q.options.count).shuffled()
        }
    }
}
