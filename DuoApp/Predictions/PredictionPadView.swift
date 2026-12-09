import LiveTiming
import SwiftUI

/// The Prediction Pad: in the `pad` region of laptop's "Predictions" (the flat half, under the
/// video) and in the "Predictions" sheet elsewhere.
///
/// - Header: "Predictions" (not in the sheet, which has it as its title), "Replay" on a replay's
///   card, and "{n} points" at picture time.
/// - The five pre-start calls ("Winner", "Podium", "Fastest lap", "Safety car?", "{CODE} finishes"
///   for your driver, hidden with no driver picked), then the two in-race calls ("Next to pit",
///   "Safety car in the next 10 laps?"). Each row: its pick, then "Locks at lights out" or
///   "Locked", then a tick or a cross and "{n} points" once the picture reaches its answer (a
///   "Next to pit" with no stop before the flag: "0 points" alone).
/// - A tap on a row that can be called now opens its picker under it: the car grid (`CallGrid`,
///   tower order, team colours; the podium is three taps in order), the finish grid (places and
///   "Out") or "Yes" / "No". Pre-start calls can be changed until lights out; an in-race call
///   locks as it is made, one open of each kind at a time (the row shows the latest made at or
///   before the picture).
/// - Footer: "Your calls stay on this iPhone."
///
/// Outcomes, the score and the grid come only from the controller's build at picture time
/// (`outcomes`, never the card's settled points), so a rewind shows "Locked" again. Only this view
/// reads them, so the once-a-second build redraws nothing else.
struct PredictionPadView: View {
    let predictions: PredictionController
    let timing: TimingController
    /// "Predictions" in the header (the sheet has it as its title instead).
    var showsTitle = true

    /// The call whose picker is open.
    @State private var editing: CallKind?
    /// The podium being picked, in order.
    @State private var podiumDraft: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
            Group {
                if let card = predictions.card {
                    ScrollView(.vertical) {
                        calls(card)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .scrollIndicators(.hidden)
                } else if !timing.hasTiming {
                    Text(timing.loadingText)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(12)
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Text(PredictionText.staysOnPhone)
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            if showsTitle {
                Text(PredictionText.title).heading(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            if predictions.card?.isReplay == true {
                Text(PredictionText.replay)
                    .font(.caption.bold())
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.raised, in: Capsule())
            }
            Text(PredictionText.points(predictions.score))
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: Calls

    private static let preStart: [CallKind] = [.winner, .podium, .fastestLap, .safetyCar, .myDriverFinish]
    private static let inRace: [CallKind] = [.nextToPit, .safetyCarInTen]

    private func calls(_ card: PredictionCard) -> some View {
        let codes = codeBook()
        return VStack(alignment: .leading, spacing: 4) {
            ForEach(Self.preStart, id: \.self) { kind in
                // "{CODE} finishes" is hidden with no driver picked (unless already called).
                if kind != .myDriverFinish || predictions.driver != nil
                    || card.calls.contains(where: { $0.kind == kind })
                {
                    row(kind, card: card, codes: codes)
                }
            }
            Divider().overlay(Theme.hairline)
                .padding(.vertical, 4)
            ForEach(Self.inRace, id: \.self) { kind in
                row(kind, card: card, codes: codes)
            }
        }
    }

    private func row(_ kind: CallKind, card: PredictionCard, codes: [String: String]) -> some View {
        let call = shownCall(kind, in: card)
        let outcome = call.flatMap { predictions.outcomes[$0.id] }
        let callable = canCall(kind, call: call, card: card)
        let open = callable && editing == kind
        return VStack(alignment: .leading, spacing: 6) {
            Button {
                podiumDraft = []
                editing = open ? nil : kind
            } label: {
                HStack(spacing: 8) {
                    Text(title(kind, call: call, codes: codes))
                        .rowTitle(.subheadline)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    if let call {
                        Text(pickText(call.pick, codes: codes))
                            .font(.subheadline.bold().monospacedDigit())
                            .fontWidth(.condensed)
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                    }
                    status(kind, call: call, outcome: outcome)
                    if callable {
                        Image(systemName: open ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .disabled(!callable)
            if open {
                picker(kind, call: call)
                    .padding(.bottom, 6)
            }
        }
    }

    /// The call a row shows: the pre-start kind's one; for an in-race kind the latest made at or
    /// before the picture time of the results shown (never one made later than the picture, after a
    /// rewind; none until a build lands).
    private func shownCall(_ kind: CallKind, in card: PredictionCard) -> Call? {
        if kind.isPreStart { return card.calls.last { $0.kind == kind } }
        guard let shownAt = predictions.builtAt else { return nil }
        return card.calls.last { $0.kind == kind && $0.madeAt <= shownAt }
    }

    /// Whether `kind` can be called now: a pre-start call before lights out until it locks (your
    /// driver's needs a driver); an in-race call from lights out to the flag, when no call of that
    /// kind is still waiting for its answer. Nothing before the first build, after a seek until
    /// the next, or without a lights-out time (F13). `make` checks again at picture time.
    private func canCall(_ kind: CallKind, call: Call?, card: PredictionCard) -> Bool {
        guard let phase = predictions.phase else { return false }
        if kind.isPreStart {
            guard phase == .beforeLightsOut, call?.lockedAt == nil else { return false }
            return kind != .myDriverFinish || predictions.driver != nil
        }
        guard phase == .racing else { return false }
        return !card.calls.contains { $0.kind == kind && waiting($0) }
    }

    /// An in-race call with no answer at picture time (or none known since a seek).
    private func waiting(_ call: Call) -> Bool {
        switch predictions.outcomes[call.id] {
        case .open?, .locked?, nil: return true
        case .right?, .partly?, .wrong?, .void?: return false
        }
    }

    @ViewBuilder
    private func status(_ kind: CallKind, call: Call?, outcome: CallOutcome?) -> some View {
        switch outcome {
        case .right(let points)?, .partly(let points)?:
            mark("checkmark", colour: Theme.timingGreen)
            pointsText(points)
        case .wrong?:
            mark("xmark", colour: Theme.flagRed)
            pointsText(0)
        case .void?:
            pointsText(0)
        case .open?, .locked?, nil:
            if let call {
                statusText(call.lockedAt == nil ? PredictionText.locksAtLightsOut : PredictionText.locked)
            } else if kind.isPreStart, predictions.phase == .beforeLightsOut {
                statusText(PredictionText.locksAtLightsOut)
            }
        }
    }

    private func mark(_ symbol: String, colour: Color) -> some View {
        Image(systemName: symbol)
            .font(.subheadline.bold())
            .foregroundStyle(colour)
    }

    private func pointsText(_ points: Int) -> some View {
        Text(PredictionText.points(points))
            .font(.caption.monospacedDigit())
            .foregroundStyle(Theme.textSecondary)
    }

    private func statusText(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)
            .lineLimit(1)
    }

    // MARK: Pickers

    @ViewBuilder
    private func picker(_ kind: CallKind, call: Call?) -> some View {
        let cars = predictions.cars
        switch kind {
        case .winner, .fastestLap, .nextToPit:
            // An in-race call is a new one each time: nothing lit.
            let picked = Set(kind.isPreStart ? [Self.car(call?.pick)].compactMap { $0 } : [])
            CallGrid(cars: cars, selected: picked) { number in commit(kind, pick: .car(number)) }
        case .podium:
            let draft = podiumDraft.isEmpty ? Self.podium(call?.pick) : podiumDraft
            let places = Dictionary(
                draft.enumerated().map { ($0.element, $0.offset + 1) },
                uniquingKeysWith: { first, _ in first })
            CallGrid(cars: cars, places: places) { number in podiumTapped(number) }
        case .safetyCar, .safetyCarInTen:
            YesNoPicker(selected: kind.isPreStart ? Self.yesNo(call?.pick) : nil) { yes in
                commit(kind, pick: .yesNo(yes))
            }
        case .myDriverFinish:
            FinishGrid(field: cars.count, selected: Self.finish(call?.pick)) { place in
                commit(kind, pick: .finish(place))
            }
        }
    }

    /// The podium: each tap adds the next place; a car tapped again goes (with the places after
    /// it). The third place makes the call.
    private func podiumTapped(_ number: String) {
        if let i = podiumDraft.firstIndex(of: number) {
            podiumDraft.removeSubrange(i...)
            return
        }
        podiumDraft.append(number)
        if podiumDraft.count == 3 { commit(.podium, pick: .podium(podiumDraft)) }
    }

    private func commit(_ kind: CallKind, pick: CallPick) {
        predictions.make(kind, pick: pick)
        editing = nil
        podiumDraft = []
    }

    // MARK: Words

    /// Codes by racing number: the grid's, else the session's drivers.
    private func codeBook() -> [String: String] {
        var codes: [String: String] = [:]
        for (number, driver) in timing.loadedSession?.drivers ?? [:] where !driver.tla.isEmpty {
            codes[number] = driver.tla
        }
        for car in predictions.cars where !car.tla.isEmpty { codes[car.number] = car.tla }
        return codes
    }

    private func title(_ kind: CallKind, call: Call?, codes: [String: String]) -> String {
        switch kind {
        case .winner: return PredictionText.winner
        case .podium: return PredictionText.podium
        case .fastestLap: return PredictionText.fastestLap
        case .safetyCar: return PredictionText.safetyCar
        case .myDriverFinish:
            let number = call?.driver ?? predictions.driver ?? ""
            return PredictionText.finishes(tla: codes[number] ?? number)
        case .nextToPit: return PredictionText.nextToPit
        case .safetyCarInTen: return PredictionText.safetyCarInTen
        }
    }

    private func pickText(_ pick: CallPick, codes: [String: String]) -> String {
        switch pick {
        case .car(let number): return codes[number] ?? number
        case .podium(let list): return list.map { codes[$0] ?? $0 }.joined(separator: " ")
        case .yesNo(let yes): return yes ? PredictionText.yes : PredictionText.no
        case .finish(let place): return place.map { "P\($0)" } ?? PredictionText.out
        }
    }

    private static func car(_ pick: CallPick?) -> String? {
        if case .car(let number)? = pick { return number }
        return nil
    }

    private static func podium(_ pick: CallPick?) -> [String] {
        if case .podium(let list)? = pick { return list }
        return []
    }

    private static func yesNo(_ pick: CallPick?) -> Bool? {
        if case .yesNo(let yes)? = pick { return yes }
        return nil
    }

    /// nil: nothing picked; `.some(nil)`: "Out".
    private static func finish(_ pick: CallPick?) -> Int?? {
        if case .finish(let place)? = pick { return .some(place) }
        return nil
    }
}

// MARK: - The button and the sheet

/// The "Predictions" control beside Then and Now: opens the pad as a sheet. Only for a race or
/// sprint with timing, never while laptop's "Predictions" layout shows the pad itself. `iconOnly`
/// on a narrow bar (the single-feed player); VoiceOver still reads "Predictions".
struct PredictionsButton: View {
    let predictions: PredictionController
    let timing: TimingController
    var iconOnly = false
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if timing.showsData, timing.isRace, !predictions.padShown {
            Button {
                onInteraction()
                predictions.showSheet()
            } label: {
                if iconOnly {
                    Image(systemName: "checklist")
                        .font(.footnote.bold())
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .videoGlass(in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                } else {
                    MultiviewChromeLabel(title: PredictionText.title, systemImage: "checklist")
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(PredictionText.title)
        }
    }
}

extension View {
    /// The "Predictions" sheet: the pad, with "Done".
    func predictionsSheet(_ predictions: PredictionController, timing: TimingController) -> some View {
        modifier(PredictionsSheet(predictions: predictions, timing: timing))
    }
}

private struct PredictionsSheet: ViewModifier {
    let predictions: PredictionController
    let timing: TimingController

    func body(content: Content) -> some View {
        let shown = predictions.sheetShown
        content.sheet(
            isPresented: Binding(
                get: { shown },
                set: { presented in
                    if !presented { predictions.hideSheet() }
                })
        ) {
            NavigationStack {
                PredictionPadView(predictions: predictions, timing: timing, showsTitle: false)
                    .themedBackground()
                    .navigationTitle(PredictionText.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { predictions.hideSheet() }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
