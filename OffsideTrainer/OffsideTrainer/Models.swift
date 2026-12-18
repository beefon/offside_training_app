import Foundation

// MARK: - Shared

struct LocalizedText: Codable, Hashable {
    let en: String
    let ru: String

    func value(_ lang: String) -> String { lang == "ru" ? ru : en }
}

struct PointData: Codable, Hashable {
    let x: Double
    let y: Double
}

// MARK: - Offside trainer

struct PlayerData: Codable, Hashable {
    let x: Double
    let y: Double
    let n: Int
    let runX: Double?
    let runY: Double?
}

struct ViaData: Codable, Hashable {
    let x: Double
    let y: Double
    let touch: Bool
    let label: String?
}

struct Scenario: Codable, Hashable, Identifiable {
    let id: String
    let isOffside: Bool
    let exempt: Bool
    let involved: String
    let subject: Int
    let animDur: Double?
    let category: LocalizedText
    let situation: LocalizedText
    let short: LocalizedText
    let noOffside: LocalizedText
    let steps: [LocalizedText]
    let ball: PointData
    let ballStart: PointData?
    let passTarget: PointData?
    let via: [ViaData]
    let red: [PlayerData]
    let blue: [PlayerData]
    let gk: PlayerData
}

struct OffsideData: Codable {
    let ui: [String: LocalizedText]
    let rules: [String: [String]]
    let viaLabels: [String: [String: String]]
    let scenarios: [Scenario]
}

// MARK: - Signals quiz

struct SignalDef: Codable, Hashable, Identifiable {
    let key: String
    let name: LocalizedText
    let label: LocalizedText
    let angle: Double?

    var id: String { key }
}

struct QuizOption: Codable, Hashable {
    let signal: String?
    let text: LocalizedText
}

struct QuizQuestion: Codable, Hashable, Identifiable {
    let id: String
    let prompt: LocalizedText
    let explanation: LocalizedText
    let correct: Int
    let options: [QuizOption]
}

struct SignalsData: Codable {
    let ui: [String: LocalizedText]
    let signals: [SignalDef]
    let questions: [QuizQuestion]
}

struct AppData: Codable {
    let offside: OffsideData
    let signals: SignalsData
}
