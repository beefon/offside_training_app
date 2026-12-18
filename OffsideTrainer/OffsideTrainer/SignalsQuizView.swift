import SwiftUI

struct SignalsQuizView: View {
    @EnvironmentObject var app: AppModel
    @EnvironmentObject var quiz: SignalsGame

    private var ui: [String: LocalizedText] { app.data.signals.ui }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                topBar
                statsRow
                if quiz.finished {
                    resultsView
                } else {
                    questionView
                }
                referenceView
                restartButton
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: Header

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(app.text(ui, "title")).font(.title3.bold())
            Text(app.text(ui, "tagline"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var statsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                statPill("✅ " + app.text(ui, "stat_correct"), "\(quiz.stats.correct)", color: Theme.ok)
                statPill("❌ " + app.text(ui, "stat_wrong"), "\(quiz.stats.wrong)", color: Theme.danger)
                statPill("📈 " + app.text(ui, "stat_accuracy"),
                         quiz.stats.total > 0 ? "\(quiz.stats.accuracy)%" : "—")
                statPill("🔥 " + app.text(ui, "stat_streak"),
                         quiz.stats.streak > 0 ? "\(quiz.stats.streak) 🔥" : "\(quiz.stats.streak)")
            }
        }
    }

    private func statPill(_ label: String, _ value: String, color: Color = .primary) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            Text(value).font(.system(size: 15, weight: .bold)).foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: Question

    @ViewBuilder
    private var questionView: some View {
        if let q = quiz.current {
            VStack(alignment: .leading, spacing: 12) {
                Text(fillTemplate(app.text(ui, "question_of"),
                                  ["n": "\(quiz.index + 1)", "m": "\(quiz.queue.count)"]))
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Text(q.prompt.value(app.lang))
                    .font(.system(size: 18, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 10) {
                    ForEach(Array(quiz.order.enumerated()), id: \.offset) { displayIndex, origIndex in
                        optionButton(q: q, displayIndex: displayIndex, origIndex: origIndex)
                    }
                }

                if quiz.answered {
                    feedbackView(q: q)
                    nextButton
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func optionButton(q: QuizQuestion, displayIndex: Int, origIndex: Int) -> some View {
        let opt = q.options[origIndex]
        let letter = String(UnicodeScalar(65 + displayIndex)!)
        let isCorrect = quiz.isCorrectOption(displayIndex)
        let isChosen = (quiz.chosen == displayIndex)

        var border = Color.gray.opacity(0.28)
        var bg = Color(.tertiarySystemGroupedBackground)
        var keyBg = Color.secondary.opacity(0.18)
        var keyFg = Theme.greenDark

        if quiz.answered {
            if isCorrect {
                border = Theme.ok
                bg = Theme.ok.opacity(0.12)
                keyBg = Theme.ok
                keyFg = .white
            } else if isChosen {
                border = Theme.danger
                bg = Theme.danger.opacity(0.10)
                keyBg = Theme.danger
                keyFg = .white
            } else {
                border = Color.gray.opacity(0.18)
            }
        }

        return Button {
            quiz.answer(displayIndex)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Text(letter)
                    .font(.system(size: 13, weight: .heavy))
                    .frame(width: 26, height: 26)
                    .background(keyBg)
                    .foregroundStyle(keyFg)
                    .clipShape(Circle())
                Text(opt.text.value(app.lang))
                    .font(.system(size: 15))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bg)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(border, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(quiz.answered)
    }

    private func feedbackView(q: QuizQuestion) -> some View {
        let correct = quiz.chosen.map { quiz.isCorrectOption($0) } ?? false
        let correctOpt = q.options[q.correct]

        return VStack(alignment: .leading, spacing: 8) {
            if correct {
                Text(app.text(ui, "correct"))
                    .font(.headline)
                    .foregroundStyle(Theme.ok)
            } else {
                Text(htmlText(fillTemplate(app.text(ui, "not_quite"),
                                           ["x": correctOpt.text.value(app.lang)])))
                    .font(.headline)
                    .foregroundStyle(Theme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(q.explanation.value(app.lang))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            if let key = correctOpt.signal, let sig = signalDef(key) {
                VStack(spacing: 6) {
                    FlagFigure(angle: sig.angle)
                        .frame(width: 122, height: 130)
                    Text(sig.label.value(app.lang))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                )
            }
        }
        .padding(.top, 4)
    }

    private var nextButton: some View {
        Button(quiz.index + 1 >= quiz.queue.count ? app.text(ui, "see_results") : app.text(ui, "next")) {
            quiz.next()
        }
        .buttonStyle(BigButtonStyle(color: Theme.green))
    }

    private func signalDef(_ key: String) -> SignalDef? {
        app.data.signals.signals.first { $0.key == key }
    }

    // MARK: Results

    private var resultsView: some View {
        let s = quiz.stats
        return VStack(alignment: .leading, spacing: 10) {
            Text(app.text(ui, "finished"))
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(htmlText(fillTemplate(app.text(ui, "results_score"),
                                       ["c": "\(s.correct)", "t": "\(s.total)", "p": "\(s.accuracy)"])))
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
            if s.correct == s.total && s.total > 0 {
                Text(app.text(ui, "perfect"))
                    .font(.headline)
                    .foregroundStyle(Theme.ok)
            } else {
                Text(app.text(ui, "review"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Button(app.text(ui, "restart")) { quiz.start() }
                .buttonStyle(BigButtonStyle(color: Theme.green))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var restartButton: some View {
        Button(app.text(ui, "restart")) { quiz.start() }
            .buttonStyle(BigButtonStyle(color: Theme.nextBlue))
    }

    // MARK: Reference

    private var referenceView: some View {
        let signals = app.data.signals.signals
        return DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(signals) { sig in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(sig.name.value(app.lang))
                            .font(.subheadline.bold())
                        HStack(alignment: .center, spacing: 10) {
                            FlagFigure(angle: sig.angle)
                                .frame(width: 96, height: 102)
                            Text(sig.label.value(app.lang))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.vertical, 4)
                    Divider()
                }
                Text(app.text(ui, "footer_note"))
                    .font(.caption)
                    .italic()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 6)
        } label: {
            Text(app.text(ui, "all_signals")).font(.subheadline.bold())
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
