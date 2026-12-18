import SwiftUI

struct OffsideTrainerView: View {
    @EnvironmentObject var app: AppModel
    @EnvironmentObject var game: OffsideGame

    @State private var toast: Toast?
    @State private var toastTask: Task<Void, Never>?

    private var ui: [String: LocalizedText] { app.data.offside.ui }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                topBar
                scenarioBanner
                PitchView()
                    .aspectRatio(PW / PH, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.black.opacity(0.25), lineWidth: 2)
                    )
                controls
                if game.phase == .result || game.phase == .replay {
                    resultView
                }
                pickerRow
                orderRow
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .overlay(alignment: .top) {
            if let toast {
                ToastView(text: toast.text, correct: toast.correct)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 10)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: toast)
    }

    // MARK: Header

    private var topBar: some View {
        statsRow
    }

    private var statsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                statPill("✅ " + app.text(ui, "stat_correct"), "\(game.stats.correctTotal)", color: Theme.ok)
                statPill("❌ " + app.text(ui, "stat_not_correct"), "\(game.stats.missed + game.stats.wrong)", color: Theme.danger)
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

    private var scenarioBanner: some View {
        let sc = game.scenario
        let num = fillTemplate(app.text(ui, "scenario_of"),
                               ["n": "\(game.index + 1)", "m": "\(game.scenarios.count)"])
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(num)
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.greenDark)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                Text(sc.category.value(app.lang))
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.green.opacity(0.15))
                    .foregroundStyle(Theme.greenDark)
                    .clipShape(Capsule())
            }
            Text(sc.situation.value(app.lang))
                .font(.system(size: 15, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: Controls

    @ViewBuilder
    private var controls: some View {
        VStack(spacing: 10) {
            switch game.phase {
            case .setup:
                Button(app.text(ui, "btn_play")) { game.start() }
                    .buttonStyle(BigButtonStyle(color: Theme.green))
            case .live:
                HStack(spacing: 10) {
                    Button(app.text(ui, "btn_offside")) { makeCall(.offside) }
                        .buttonStyle(BigButtonStyle(color: Theme.ok))
                    Button(app.text(ui, "btn_no_offside")) { makeCall(.no) }
                        .buttonStyle(BigButtonStyle(color: Theme.danger))
                }
                Button(app.text(ui, "btn_replay")) { game.replay() }
                    .buttonStyle(BigButtonStyle(color: Theme.purple))
            case .replay, .result:
                Button(app.text(ui, "btn_replay")) { game.replay() }
                    .buttonStyle(BigButtonStyle(color: Theme.purple))
                Button(app.text(ui, "btn_next")) { game.next() }
                    .buttonStyle(BigButtonStyle(color: Theme.nextBlue))
            }
        }
    }

    // MARK: Judging + toast

    private func makeCall(_ choice: OffsideChoice) {
        let correct = (choice == .offside) == game.scenario.isOffside
        showToast(correct: correct)
        game.judge(choice)
    }

    private func showToast(correct: Bool) {
        let text = correct
            ? (app.lang == "ru" ? "✅ Верно" : "✅ Correct")
            : (app.lang == "ru" ? "❌ Неверно" : "❌ Incorrect")
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            toast = Toast(text: text, correct: correct)
        }
        toastTask?.cancel()
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                toast = nil
            }
        }
    }

    // MARK: Result

    private var resultView: some View {
        let sc = game.scenario
        let lang = app.lang
        return VStack(alignment: .leading, spacing: 8) {
            if sc.isOffside {
                if game.lastCorrect {
                    Text(htmlText(app.text(ui, "result_correct_offside")))
                        .font(.headline)
                        .foregroundStyle(Theme.ok)
                    refLine(sc, lang)
                    Text(app.text(ui, "result_right_call")
                         + (sc.involved == "play" ? " " + app.text(ui, "result_interfered") : ""))
                        .font(.subheadline)
                    if !sc.steps.isEmpty {
                        DisclosureGroup {
                            stepsList(sc)
                                .padding(.top, 4)
                        } label: {
                            Text(app.text(ui, "result_show_reasoning"))
                                .font(.subheadline.bold())
                        }
                    }
                } else {
                    Text(app.text(ui, "result_missed"))
                        .font(.headline)
                        .foregroundStyle(Theme.danger)
                    refLine(sc, lang)
                    Text(app.text(ui, "result_here_why")).font(.subheadline)
                    stepsList(sc)
                }
            } else {
                if game.lastChoice == .offside {
                    Text(app.text(ui, "result_no_offside"))
                        .font(.headline)
                        .foregroundStyle(Theme.ok)
                } else {
                    Text(app.text(ui, "result_correct_playon"))
                        .font(.headline)
                        .foregroundStyle(Theme.ok)
                }
                refLine(sc, lang)
                Text(htmlText(sc.noOffside.value(lang)))
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func refLine(_ sc: Scenario, _ lang: String) -> some View {
        Text(htmlText(sc.short.value(lang)))
            .font(.subheadline.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.ok.opacity(0.10))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Theme.ok.opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func stepsList(_ sc: Scenario) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(sc.steps.enumerated()), id: \.offset) { idx, step in
                HStack(alignment: .top, spacing: 6) {
                    Text("\(idx + 1).").font(.subheadline.bold())
                    Text(htmlText(step.value(app.lang)))
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: Scenario picker & order

    private var pickerRow: some View {
        Menu {
            ForEach(Array(game.scenarios.enumerated()), id: \.offset) { idx, sc in
                Button {
                    game.load(idx)
                } label: {
                    Text("#\(idx + 1) — \(sc.category.value(app.lang))")
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text("#\(game.index + 1) — \(game.scenario.category.value(app.lang))")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var orderRow: some View {
        HStack(spacing: 10) {
            Text(app.text(ui, "order_label"))
                .font(.footnote)
                .foregroundStyle(.secondary)
            Picker("", selection: Binding(get: { game.randomOrder }, set: { game.setRandomOrder($0) })) {
                Text(app.text(ui, "order_sequential")).tag(false)
                Text(app.text(ui, "order_random")).tag(true)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
        }
    }

}

// MARK: - Toast

struct Toast: Equatable {
    let text: String
    let correct: Bool
}

struct ToastView: View {
    let text: String
    let correct: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(correct ? Theme.okDark : Theme.dangerDark)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }
}
