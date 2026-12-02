import Multiview
import SwiftUI

// E25 More feeds: its views, and its registration (which builds its More page). Kept apart from
// `MoreFeedsController`, which has no SwiftUI.

/// "The phone is warm — showing four feeds", at the top of the multiview while the heat guard
/// holds feeds 5 to 9 and at least one of those slots has a feed. Clear glass over the video, as
/// the hinge dial's chip; never takes a touch.
struct HeatNote: View {
    let moreFeeds: MoreFeedsController
    let multiview: MultiviewController
    /// Room above it in the multiview's top stack.
    let topInset: CGFloat

    var body: some View {
        ZStack {
            if moreFeeds.warm, multiview.slots.dropFirst(MultiviewController.baseSlotCount).contains(where: { $0 != nil }) {
                Text(WideText.warm)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .videoGlass(in: Capsule())
                    .padding(.top, topInset)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: moreFeeds.warm)
    }
}

/// Settings › Experiments › "More than four feeds" › More: "Pretend the phone is warm" (the
/// simulator never warms): the guard reads "serious" for 3 minutes, from now.
struct MoreFeedsMorePage: View {
    let moreFeeds: MoreFeedsController

    var body: some View {
        List {
            Section {
                Button(WideText.pretendWarm) { moreFeeds.pretendWarm() }
            } footer: {
                if moreFeeds.warm {
                    Text(WideText.warm)
                }
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .navigationTitle(ExperimentText.title(.moreFeeds))
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension MoreFeedsController {
    /// Made in `AppModel`: "More than four feeds" in Settings › Experiments, with its More page.
    static func registered(gate: ExperimentGate) -> MoreFeedsController {
        let moreFeeds = MoreFeedsController(gate: gate)
        gate.register(.moreFeeds, more: { [weak moreFeeds] in
            guard let moreFeeds else { return AnyView(EmptyView()) }
            return AnyView(MoreFeedsMorePage(moreFeeds: moreFeeds))
        })
        return moreFeeds
    }
}
