import SwiftUI

struct RulesView: View {
    @EnvironmentObject var app: AppModel

    private var ui: [String: LocalizedText] { app.data.offside.ui }

    private var rules: [String] {
        app.data.offside.rules[app.lang] ?? app.data.offside.rules["en"] ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(app.text(ui, "rules_title"))
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(Array(rules.enumerated()), id: \.offset) { idx, rule in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(idx + 1)")
                            .font(.caption.bold())
                            .frame(width: 24, height: 24)
                            .background(Theme.green.opacity(0.15))
                            .foregroundStyle(Theme.greenDark)
                            .clipShape(Circle())
                        Text(htmlText(rule))
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text(app.text(ui, "rules_fine"))
                    .font(.caption)
                    .italic()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
    }
}
