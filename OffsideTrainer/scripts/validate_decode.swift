import Foundation

@main
struct ValidateDecode {
    static func main() throws {
        let path = CommandLine.arguments[1]
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let decoded = try JSONDecoder().decode(AppData.self, from: data)
        print("decoded ok: scenarios=\(decoded.offside.scenarios.count) questions=\(decoded.signals.questions.count)")
        if let first = decoded.offside.scenarios.first {
            print("first scenario: \(first.id) offside=\(first.isOffside) steps=\(first.steps.count)")
        }
        if let q = decoded.signals.questions.first {
            print("first question: \(q.id) options=\(q.options.count)")
        }
    }
}
