import LiveTiming
import Multiview
import SwiftUI

/// E28 Two-audience tent's chip in the multiview's top bar ("Tent", its icon alone on the closed
/// phone's narrow bar): opens the panel. It shows whenever the switch is on, lit while the outer
/// screen shows the tent.
struct TentButton: View {
    let tent: TentController
    let iconOnly: Bool
    let onInteraction: @MainActor () -> Void

    var body: some View {
        let lit = tent.active
        Button {
            onInteraction()
            tent.panelShown = true
        } label: {
            if iconOnly {
                Image(systemName: "tent")
                    .font(.footnote.bold())
                    .foregroundStyle(lit ? Theme.accent : .white)
                    .frame(width: 32, height: 32)
                    .videoGlass(in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            } else {
                MultiviewChromeLabel(title: TentText.tent, systemImage: "tent")
            }
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(TentText.tent)
        .accessibilityAddTraits(lit ? .isSelected : AccessibilityTraits())
    }
}

/// The Tent panel, a small sheet over the multiview: "Outer screen" with the page ◀ ▶ (Picture,
/// Radio, Gap) and "Driver" ◀ ▶ (race order at picture time, from the driver shown). With
/// VoiceOver each row is one adjustable element. While iOS hasn't offered the outer screen after a
/// multiview without it, the row's line shows here too.
struct TentPanel: View {
    let tent: TentController

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            row(title: TentText.outerScreen, value: TentText.page(tent.state.page),
                canBack: ClosedPager.page(from: tent.state.page, up: false) != nil,
                canForward: ClosedPager.page(from: tent.state.page, up: true) != nil,
                step: { tent.step(page: $0) })
            row(title: TentText.driver, value: driverCode ?? "",
                canBack: driverCode != nil, canForward: driverCode != nil,
                step: { tent.step(driver: $0) })
            if let note = tent.note, !tent.outerConnected {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .presentationDetents([.height(tent.note != nil && !tent.outerConnected ? 230 : 190)])
        .presentationDragIndicator(.visible)
    }

    /// The shown driver's code; nil with no session or cars.
    private var driverCode: String? {
        guard let number = tent.shown else { return nil }
        let drivers = tent.timing.loadedSession?.drivers ?? [:]
        return CompanionModels.code(number, drivers: drivers)
    }

    private func row(title: String, value: String, canBack: Bool, canForward: Bool,
                     step: @escaping @MainActor (Bool) -> Void) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .heading(.subheadline)
            Spacer(minLength: 8)
            arrow("chevron.left", enabled: canBack) { step(false) }
            Text(value)
                .font(.body.bold())
                .monospacedDigit()
                .frame(minWidth: 72)
                .lineLimit(1)
            arrow("chevron.right", enabled: canForward) { step(true) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { direction in
            let forward = direction == .increment
            if forward ? canForward : canBack { step(forward) }
        }
    }

    private func arrow(_ symbol: String, enabled: Bool, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.bold())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.glass)
        .disabled(!enabled)
    }
}

extension View {
    /// E28 Two-audience tent, on the multiview while it shows with the switch on: hands the fold
    /// to the tent and runs its tick (`TentController.run(fold:)`), and shows the panel as a
    /// sheet while `panelShown`. Nothing with nil.
    func tentPanel(_ tent: TentController?, fold: FoldState) -> some View {
        modifier(TentPanelHost(tent: tent, fold: fold))
    }
}

private struct TentPanelHost: ViewModifier {
    let tent: TentController?
    let fold: FoldState

    @ViewBuilder
    func body(content: Content) -> some View {
        if let tent {
            let shown = tent.panelShown
            content
                .task { await tent.run(fold: fold) }
                .sheet(isPresented: Binding(
                    get: { shown },
                    set: { presented in
                        if !presented { tent.panelShown = false }
                    })
                ) {
                    TentPanel(tent: tent)
                }
        } else {
            content
        }
    }
}
