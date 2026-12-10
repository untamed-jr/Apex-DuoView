import Multiview
import SwiftUI

/// B8-SP: "Watch together" in the player's and the multiview's top bar. Shows while on a FaceTime
/// call with a replay playing (`WatchTogetherController.offers`); a tap shares it. While together
/// it reads "Together", lit, and opens a menu: who else is watching, and "Stop watching together".
/// `iconOnly`: the single player's bar, where the buttons are icons.
struct WatchTogetherButton: View {
    let together: WatchTogetherController
    /// The multiview's button (else the single player's).
    let multiview: Bool
    var iconOnly = false
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if together.offers(multiview: multiview) {
            if together.together {
                stopMenu
            } else {
                shareButton
            }
        }
    }

    private var shareButton: some View {
        Button {
            onInteraction()
            together.share(multiview: multiview)
        } label: {
            label(WatchTogetherText.button, lit: false)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(WatchTogetherText.button)
    }

    private var stopMenu: some View {
        Menu {
            Section(WatchTogetherText.watching(others: together.others)) {
                Button(role: .destructive) {
                    onInteraction()
                    together.leave()
                } label: {
                    Label(WatchTogetherText.stop, systemImage: "xmark")
                }
            }
        } label: {
            label(WatchTogetherText.together, lit: true)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .fixedSize()
        .simultaneousGesture(TapGesture().onEnded { onInteraction() })
        .accessibilityLabel(WatchTogetherText.watching(others: together.others))
    }

    @ViewBuilder
    private func label(_ title: String, lit: Bool) -> some View {
        if iconOnly {
            Image(systemName: "shareplay")
                .font(.footnote.bold())
                .foregroundStyle(lit ? Theme.accent : Color.white)
                .frame(width: 32, height: 32)
                .videoGlass(in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        } else {
            MultiviewChromeLabel(title: title, systemImage: "shareplay", lit: lit)
        }
    }
}
