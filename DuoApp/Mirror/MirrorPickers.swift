import LiveTiming
import Multiview
import SwiftUI

/// "Pick two laps": one lap each of two different cars, from the laps that have ended at picture
/// time (`MirrorLap.pickableLaps`), newest first, each with its time; the car's quickest is in
/// purple. A car's menu changes the car (in race order). Done once both laps are picked.
struct MirrorLapPicker: View {
    let session: LoadedSession
    /// Picture time when the picker opened.
    let t: UTCms
    let order: [String]
    let onPick: @MainActor (LapPick, LapPick) -> Void

    @State private var cars: [String]
    @State private var picked: [Int?]
    @Environment(\.dismiss) private var dismiss

    /// `start`: the laps in use; `fallbackCars`: the cars to start from without them.
    init(
        session: LoadedSession, at t: UTCms, order: [String], start: (LapPick, LapPick)?,
        fallbackCars: (String, String)?, onPick: @escaping @MainActor (LapPick, LapPick) -> Void
    ) {
        self.session = session
        self.t = t
        self.order = order
        self.onPick = onPick
        if let start {
            _cars = State(initialValue: [start.0.car, start.1.car])
            _picked = State(initialValue: [start.0.lap, start.1.lap])
        } else {
            let first = fallbackCars ?? (order.first ?? "", order.dropFirst().first ?? "")
            _cars = State(initialValue: [first.0, first.1])
            _picked = State(initialValue: [nil, nil])
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(0..<2, id: \.self) { side in
                    Section {
                        laps(side: side)
                    } header: {
                        carMenu(side: side)
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .themedBackground()
            .navigationTitle(MirrorText.pickTwoLaps)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if let x = picked[0], let y = picked[1] {
                            onPick(LapPick(car: cars[0], lap: x), LapPick(car: cars[1], lap: y))
                        }
                        dismiss()
                    }
                    .disabled(picked[0] == nil || picked[1] == nil || cars[0] == cars[1])
                }
            }
        }
    }

    /// The car's code and team colour; the menu offers every car but the other side's.
    private func carMenu(side: Int) -> some View {
        let car = cars[side]
        return Menu {
            ForEach(order.filter { $0 != cars[1 - side] }, id: \.self) { number in
                Button {
                    cars[side] = number
                    picked[side] = nil
                } label: {
                    if number == car {
                        Label(code(number), systemImage: "checkmark")
                    } else {
                        Text(code(number))
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(Theme.teamColour(session.drivers[car]?.teamColour ?? ""))
                    .frame(width: 3, height: 18)
                Text(car.isEmpty ? ConsoleText.absent : code(car))
                    .font(.subheadline)
                    .bold()
                    .fontWidth(.condensed)
                    .foregroundStyle(Theme.textPrimary)
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .textCase(nil)
    }

    @ViewBuilder
    private func laps(side: Int) -> some View {
        let car = cars[side]
        let laps = car.isEmpty ? [] : MirrorLap.pickableLaps(of: car, at: t, session: session)
        let quickest = laps.compactMap(\.lapMs).min()
        ForEach(Array(laps.reversed()), id: \.lap) { lap in
            Button {
                picked[side] = lap.lap
            } label: {
                HStack(spacing: 12) {
                    Text(RadioModels.label(.lap(lap.lap)) ?? "")
                        .rowTitle()
                    Spacer()
                    if let ms = lap.lapMs {
                        Text(Tower.lapText(ms))
                            .font(.body.monospacedDigit())
                            .foregroundStyle(ms == quickest ? Theme.timingPurple : Theme.textSecondary)
                    }
                    if picked[side] == lap.lap {
                        Image(systemName: "checkmark")
                            .foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityAddTraits(picked[side] == lap.lap ? .isSelected : AccessibilityTraits())
        }
    }

    private func code(_ number: String) -> String {
        CompanionModels.code(number, drivers: session.drivers)
    }
}

/// Mirror Lap's own controls, under the right screen's onboard: the pause's line (or "not
/// available"), the first-time hint, "Racing" · "Lap against lap", and "Pick two cars" (racing)
/// or "Pick two laps" and "Fastest laps" (lap against lap). "Pick two laps" stands out when there
/// are no laps to mirror (none picked, or the last pair's lap is done).
struct MirrorModePanel: View {
    let mirror: MirrorLapController
    let timing: TimingController
    /// Over the bottom of the tile (too little room under it): on glass.
    let overTile: Bool
    /// A picker came (true) or went: the multiview counts it as a cover.
    let onPicker: @MainActor (Bool) -> Void

    @State private var pickingCars = false
    @State private var pickingLaps = false

    var body: some View {
        VStack(spacing: 8) {
            if let line = MirrorLine.text(mirror, session: timing.loadedSession) {
                note(line)
            }
            if mirror.showsHint {
                note(MirrorText.firstTimeHint)
            }
            Picker(MirrorText.title, selection: Binding(get: { mirror.mode }, set: { mirror.setMode($0) })) {
                Text(MirrorText.racing).tag(MirrorMode.racing)
                Text(MirrorText.lapAgainstLap).tag(MirrorMode.lapAgainstLap)
            }
            .pickerStyle(.segmented)
            .frame(minHeight: 44)
            HStack(spacing: 8) {
                switch mirror.mode {
                case .racing:
                    button(MirrorText.pickTwoCars, prominent: false) { pickingCars = true }
                case .lapAgainstLap:
                    button(MirrorText.pickTwoLaps, prominent: needsLaps) { pickingLaps = true }
                    button(MirrorText.fastestLaps, prominent: false) { mirror.useFastestLaps() }
                }
            }
        }
        .padding(overTile ? 10 : 0)
        .background {
            if overTile {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .fill(Theme.background.opacity(0.85))
            }
        }
        .disabled(mirror.unavailable)
        .sheet(isPresented: $pickingCars) {
            if let session = timing.loadedSession {
                GapPairPicker(
                    session: session, order: mirror.order(),
                    start: mirror.shownPair.map { [$0.0, $0.1] } ?? [],
                    title: MirrorText.pickTwoCars
                ) { picked in
                    if picked.count == 2 { mirror.setPair(picked[0], picked[1]) }
                }
                .countsAsPlayerCover(onPicker)
            }
        }
        .sheet(isPresented: $pickingLaps) {
            if let session = timing.loadedSession {
                MirrorLapPicker(
                    session: session, at: timing.pictureTime ?? .min, order: mirror.order(),
                    start: mirror.laps, fallbackCars: mirror.shownPair
                ) { x, y in
                    mirror.setLaps(x, y)
                }
                .countsAsPlayerCover(onPicker)
            }
        }
    }

    /// No laps to mirror: none picked, or the pair's lap is done.
    private var needsLaps: Bool {
        mirror.laps == nil || mirror.state == .paused(.lapDone)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func button(_ title: String, prominent: Bool, action: @escaping () -> Void) -> some View {
        let label = Text(title)
            .font(.footnote.bold())
            .fontWidth(.condensed)
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: 36)
        if prominent {
            Button(action: action) { label }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
        } else {
            Button(action: action) { label }
                .buttonStyle(.bordered)
                .tint(.white)
        }
    }
}
