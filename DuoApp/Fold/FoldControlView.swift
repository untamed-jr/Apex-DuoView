import SwiftUI

/// Where the floating fold control sits, and whether it is open. Kept by `FloatingFoldControl`
/// for the app's run: turning Simulate fold off and on again finds the chip where it was left; a
/// relaunch starts at the default spot.
@MainActor
@Observable
final class FoldControlPlacement {
    /// The chip's centre in the window, inside the safe area; nil until it is first dragged (the
    /// default spot, `FoldControlView.defaultCenter`).
    var center: CGPoint?
    var expanded = false
    /// The control's frame in the window's coordinates: the only place its window takes touches
    /// (`FoldControlWindow.hitTest`). Not observed: nothing draws from it.
    @ObservationIgnored var touchFrame: CGRect = .zero
}

/// Settings › Debug's fold simulator as a small control floating over the whole app, the players
/// included, while Simulate fold is on (`FloatingFoldControl` puts it in its own window).
/// Collapsed, it is a chip that says the simulated posture and hinge angle ("Fold: Book 95°") and
/// can be dragged anywhere on the screen. Tapped, it opens the same Posture choices and Hinge
/// angle slider as Settings, through the same `FakeFoldProvider` calls; the close button folds it
/// back into the chip.
///
/// Coordinates: the reader keeps the safe area, so the control never sits under the notch or the
/// home indicator; the drag reads its translation in the reader's named space, which doesn't move
/// with the chip.
struct FoldControlView: View {
    let fold: FoldState
    let placement: FoldControlPlacement
    /// The control's size, for keeping it whole on the screen.
    @State private var size: CGSize = .zero
    /// The control's centre when the drag began.
    @State private var dragOrigin: CGPoint?

    private var fake: FakeFoldProvider { FakeFoldProvider(state: fold) }

    /// The reader's space, typed so the drag takes the coordinate-space protocol's initialiser.
    private static var space: NamedCoordinateSpace { .named("foldControl") }
    static let panelWidth: CGFloat = 320

    var body: some View {
        GeometryReader { proxy in
            let bounds = proxy.size
            let center = Self.clamped(placement.center ?? Self.defaultCenter(in: bounds), size: size, in: bounds)
            control(bounds: bounds, center: center)
                .fixedSize()
                .background {
                    GeometryReader { frame in
                        Color.clear
                            .onChange(of: frame.frame(in: .global), initial: true) { _, rect in
                                placement.touchFrame = rect
                                if size != rect.size { size = rect.size }
                            }
                    }
                }
                .position(center)
        }
        .coordinateSpace(Self.space)
    }

    @ViewBuilder
    private func control(bounds: CGSize, center: CGPoint) -> some View {
        if placement.expanded {
            panel(bounds: bounds, center: center)
        } else {
            chip(bounds: bounds, center: center)
        }
    }

    // MARK: Collapsed

    private func chip(bounds: CGSize, center: CGPoint) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "rectangle.split.2x1")
                .accessibilityHidden(true)
            Text(chipText)
                .monospacedDigit()
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.textPrimary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.surface.opacity(Theme.panelOpacity), in: Capsule())
        .overlay { Capsule().strokeBorder(Theme.hairline, lineWidth: 1) }
        .contentShape(Capsule())
        .onTapGesture { open(true) }
        .gesture(drag(bounds: bounds, center: center))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(chipText)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open(true) }
    }

    /// "Fold: Book 95°".
    private var chipText: String {
        "Fold: \(fold.posture.label) \(Self.angleText(fold.hingeAngle ?? FakeFoldProvider.defaultAngle))"
    }

    // MARK: Open

    private func panel(bounds: CGSize, center: CGPoint) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // The header drags the panel; the slider and the choices below keep their own touches.
            HStack {
                Text("Simulate fold")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer(minLength: 8)
                Button {
                    open(false)
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            .contentShape(Rectangle())
            .gesture(drag(bounds: bounds, center: center))
            Picker(
                "Posture",
                selection: Binding(
                    get: { fold.posture },
                    set: { fake.setPosture($0) })
            ) {
                ForEach(Posture.allCases, id: \.self) { posture in
                    Text(posture.label).tag(posture)
                }
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading, spacing: 4) {
                LabeledContent("Hinge angle", value: Self.angleText(fold.hingeAngle ?? FakeFoldProvider.defaultAngle))
                    .font(.footnote)
                    .accessibilityHidden(true)
                Slider(
                    value: Binding(
                        get: { fold.hingeAngle ?? FakeFoldProvider.defaultAngle },
                        set: { fake.setAngle($0) }),
                    in: FakeFoldProvider.angleRange,
                    step: 1
                )
                .accessibilityLabel("Hinge angle")
                .accessibilityValue(Self.angleText(fold.hingeAngle ?? FakeFoldProvider.defaultAngle))
                .tint(Theme.accent)
            }
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(12)
        .frame(width: Self.panelWidth)
        .background(
            Theme.surface.opacity(Theme.panelOpacity), in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.hairline, lineWidth: 1)
        }
    }

    private func open(_ expanded: Bool) {
        withAnimation(.snappy) { placement.expanded = expanded }
    }

    // MARK: Moving

    /// Drags the control; let go, it is kept whole on the screen.
    private func drag(bounds: CGSize, center: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: Self.space)
            .onChanged { value in
                let origin = dragOrigin ?? center
                if dragOrigin == nil { dragOrigin = origin }
                placement.center = CGPoint(
                    x: origin.x + value.translation.width, y: origin.y + value.translation.height)
            }
            .onEnded { _ in
                placement.center = Self.clamped(placement.center ?? center, size: size, in: bounds)
                dragOrigin = nil
            }
    }

    /// The first spot: near the left edge, a little above the middle, clear of the players' top
    /// chips and bottom controls.
    static func defaultCenter(in bounds: CGSize) -> CGPoint {
        CGPoint(x: 100, y: bounds.height * 0.4)
    }

    /// `point` moved just enough for a control of `size` centred on it to lie inside `bounds`.
    static func clamped(_ point: CGPoint, size: CGSize, in bounds: CGSize) -> CGPoint {
        let halfWidth = min(size.width, bounds.width) / 2
        let halfHeight = min(size.height, bounds.height) / 2
        return CGPoint(
            x: min(max(point.x, halfWidth), max(bounds.width - halfWidth, halfWidth)),
            y: min(max(point.y, halfHeight), max(bounds.height - halfHeight, halfHeight)))
    }

    /// "95°", as Settings writes it.
    private static func angleText(_ degrees: Double) -> String {
        "\(degrees.formatted(.number.precision(.fractionLength(0))))°"
    }
}
