import LiveTiming
import Multiview
import SwiftUI

/// Mirror Lap's one-line header over each picture (`DataRegions.leftHeader`, `rightHeader`, 44 pt
/// tall, as wide as the tile): the code, team colour, position and lap of the onboard in that
/// screen's slot (0 left, 1 right), so the header and the picture always agree. The held car's
/// position and lap are read where its picture is (picture time less the lag), never after
/// picture time; just after a seek, until the mirror reads again (`afterSeek`), neither shows. A
/// tap opens the pair's picker (racing, `GapPairPicker`) or the laps' picker (lap
/// against lap, `MirrorLapPicker`).
struct MirrorHeader: View {
    let controller: MultiviewController
    let mirror: MirrorLapController
    let timing: TimingController
    /// 0: the left screen; 1: the right.
    let side: Int
    /// The picker came (true) or went: the multiview counts it as a cover.
    let onPicker: @MainActor (Bool) -> Void

    @State private var picking = false

    var body: some View {
        let number = controller.onboardNumber(inSlot: side)
        Button {
            picking = true
        } label: {
            // 2 Hz: position and lap are read at picture time, which isn't observed.
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                label(number: number)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(mirror.mode == .racing ? MirrorText.pickTwoCars : MirrorText.pickTwoLaps)
        .sheet(isPresented: $picking) {
            if let session = timing.loadedSession {
                picker(session: session)
                    .countsAsPlayerCover(onPicker)
            }
        }
    }

    @ViewBuilder
    private func picker(session: LoadedSession) -> some View {
        let t = timing.pictureTime ?? .min
        switch mirror.mode {
        case .racing:
            GapPairPicker(
                session: session, order: mirror.order(),
                start: mirror.shownPair.map { [$0.0, $0.1] } ?? [],
                title: MirrorText.pickTwoCars
            ) { picked in
                if picked.count == 2 { mirror.setPair(picked[0], picked[1]) }
            }
        case .lapAgainstLap:
            MirrorLapPicker(
                session: session, at: t, order: mirror.order(), start: mirror.laps,
                fallbackCars: mirror.shownPair
            ) { x, y in
                mirror.setLaps(x, y)
            }
        }
    }

    private func label(number: String?) -> some View {
        let session = timing.loadedSession
        let header = number.flatMap { number in
            session.map { CompanionModels.scannerHeader(number: number, at: moment(of: number), session: $0) }
        }
        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Theme.teamColour(header?.teamColour ?? ""))
                .frame(width: 3, height: 20)
            Text(header?.code ?? ConsoleText.absent)
                .font(.subheadline)
                .bold()
                .fontWidth(.condensed)
                .foregroundStyle(Theme.textPrimary)
            if let position = header?.position {
                Text(position)
                    .font(.footnote.bold().monospacedDigit())
                    .fontWidth(.condensed)
                    .foregroundStyle(Theme.textSecondary)
            }
            if let lap = header?.lap {
                Text(lap)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.down")
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
                .accessibilityHidden(true)
        }
        .lineLimit(1)
    }

    /// Where this car's picture is: picture time, less the lag for the held car. nil (no position
    /// or lap) just after a seek: the reading is gone, and the held feed may still run behind.
    private func moment(of number: String) -> UTCms? {
        guard !mirror.afterSeek, let t = timing.pictureTime else { return nil }
        if case .mirroring(let reading)? = mirror.state, reading.held == number { return t - reading.lagMs }
        return t
    }
}
