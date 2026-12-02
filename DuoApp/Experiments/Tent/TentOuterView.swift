import Multiview
import SwiftUI

/// E28 Two-audience tent: the outer screen, in the tent's own window (`TentSceneDelegate`). Black
/// unless `TentController.showing`; then the remembered page:
/// - Picture: the multiview's main feed through a second layer on the same player
///   (`PlayerLayerView`), aspect-fit and silent. It follows the main feed (⟳, a tap, a corner cut).
/// - Radio: the closed phone's Radio Scanner for the tent's driver (`TentController.shown`).
/// - Gap: the closed phone's Gap Thermometer for that driver and the nearer car ahead or behind
///   at picture time (`TentController.pair`, held so it doesn't flip).
///
/// The pages read picture time themselves, as on the closed phone; a seek rebuilds them at once
/// (`generation`), so nothing read before it stays up. No touch reaches them, so nothing here
/// changes the closed phone's own choices (`CompanionSettings`).
struct TentOuterView: View {
    let tent: TentController
    /// The switch went off while this shows: the scene lets the display go.
    var onSwitchOff: @MainActor () -> Void = {}

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black
                if tent.showing {
                    page(size: proxy.size)
                        .transition(.opacity)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .preferredColorScheme(.dark)
        // Its own window: the app root's tint, as the main window has it.
        .tint(Theme.textPrimary)
        .animation(.easeInOut(duration: 0.25), value: tent.state.page)
        .onChange(of: tent.isEnabled) { _, on in
            if !on { onSwitchOff() }
        }
    }

    @ViewBuilder
    private func page(size: CGSize) -> some View {
        switch tent.state.page {
        case .picture:
            PlayerLayerView(player: tent.mainPlayer)
        case .radio:
            if let driver = tent.shown {
                RadioScannerView(radio: tent.radio, timing: tent.timing, settings: tent.companionSettings, size: size,
                                 onPageSwipe: { _ in }, onBackground: {}, tentDriver: driver)
                    .background(Theme.background)
                    .id(tent.generation)
            }
        case .gap:
            if let driver = tent.shown {
                GapThermometerView(timing: tent.timing, companion: tent.companion, settings: tent.companionSettings,
                                   size: size, onPageSwipe: { _ in }, onBackground: {}, onPicker: { _ in },
                                   tentDriver: driver, tentPair: tent.pair)
                    .background(Theme.background)
                    .id(tent.generation)
            }
        }
    }
}
