import AVKit
import Multiview
import SwiftUI
import UIKit

/// B8-TV: the multiview top bar's "AirPlay" chip. It looks like the other chips (its icon red while
/// the main feed plays on the TV); Apple's route picker lies over it, see-through, and takes the
/// tap, so the system's AirPlay list opens from anywhere on the chip.
struct TVAirPlayChip: View {
    let tv: TVAndDuoController
    /// The top bar's touch: keeps the controls showing while the AirPlay list is used.
    let onInteraction: @MainActor () -> Void

    var body: some View {
        MultiviewChromeLabel(title: TVText.chip, systemImage: "airplayvideo", lit: tv.onTV)
            .overlay {
                ClearRoutePicker()
            }
            .simultaneousGesture(TapGesture().onEnded { onInteraction() })
            .fixedSize()
            .accessibilityElement(children: .contain)
    }
}

/// Apple's AirPlay picker with its own icon hidden: the chip underneath shows through.
private struct ClearRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.prioritizesVideoDevices = true
        picker.tintColor = .clear
        picker.activeTintColor = .clear
        picker.backgroundColor = .clear
        picker.accessibilityLabel = TVText.chip
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

/// B8-TV: over the main tile while its feed plays on the TV: "On your TV" and the feed's name, on
/// black. Touches pass through to the tile (a tap still swaps, a hold still drags).
struct OnYourTVNote: View {
    let tv: TVAndDuoController
    let feedTitle: String

    var body: some View {
        if tv.onTV {
            ZStack {
                Color.black
                VStack(spacing: 6) {
                    Image(systemName: "airplayvideo")
                        .font(.title2)
                        .foregroundStyle(Theme.accent)
                    Text(TVText.onTV)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)
                    if !feedTitle.isEmpty {
                        Text(feedTitle)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                }
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TVText.accessibility(feed: feedTitle))
        }
    }
}
