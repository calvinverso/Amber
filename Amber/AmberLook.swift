import SwiftUI

/// Amber's backdrop: a glowing blob in the icon's colors, over black in dark mode and over
/// white in light mode. It holds the whole app; Liquid Glass cards float above it.
///
/// The blob is three soft circles of color, blurred together, each drifting on its own slow
/// wave, like a lava lamp. Their sizes come from the screen's shorter side, so they stay
/// round on a tall phone, an unfolded Duo or in landscape.
struct AmberBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // The timeline pauses with Reduce Motion, which leaves the blob still.
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    circle(palette.glow, diameter: side * 0.9, at: drift(time, speed: 0.35, x: 0.5, y: 0.45, by: 0.1), in: proxy.size)
                    circle(palette.core, diameter: side * 0.7, at: drift(time, speed: 0.5, x: 0.45, y: 0.55, by: 0.15), in: proxy.size)
                    circle(palette.touch, diameter: side * 0.45, at: drift(time, speed: 0.42, x: 0.6, y: 0.4, by: 0.18), in: proxy.size)
                }
                .blur(radius: side * 0.18)
            }
            .background(palette.edge)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func circle(_ color: Color, diameter: CGFloat, at point: CGPoint, in size: CGSize) -> some View {
        Circle()
            .fill(color)
            .frame(width: diameter, height: diameter)
            .position(x: point.x * size.width, y: point.y * size.height)
    }

    /// A point that wanders around (`x`, `y`), as fractions of the screen, by up to `by`.
    /// Different speeds keep the circles out of step, so the blob never loops obviously.
    private func drift(_ time: TimeInterval, speed: Double, x: Double, y: Double, by amount: Double) -> CGPoint {
        CGPoint(x: x + sin(time * speed) * amount, y: y + cos(time * speed * 1.3) * amount)
    }

    private var palette: (edge: Color, glow: Color, core: Color, touch: Color) {
        if colorScheme == .dark {
            // The core is deepened so white text on the glass above it keeps 4.5:1 even where
            // the blob is brightest (it measured 4.3:1 at 0.2, and 2.9:1 for the gray stat titles).
            (.black, .amberCrimson, Color.amberEmber.mix(with: .black, by: 0.4), Color.amberHeart.opacity(0.35))
        } else {
            (.white, .amberHeart, Color.amberEmber.mix(with: .white, by: 0.35), Color.amberCrimson.opacity(0.25))
        }
    }
}

/// The app icon drawn in the app: the flame with the heart inside, on its white tile.
/// Shapes and colors come from the asset catalog, copied from `AppIcon.icon`.
struct AmberMark: View {
    var body: some View {
        ZStack {
            Image(.flame)
                .resizable()
                .foregroundStyle(LinearGradient.amberFlame)
            Image(.heart)
                .resizable()
                .foregroundStyle(.amberHeart)
        }
        .scaledToFit()
        // Same rounded-square shape as an icon on the Home Screen. The corner is a share of the
        // tile's width, so the shape holds when the tile grows with the text size.
        .background {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: proxy.size.width * 0.225, style: .continuous)
                    .fill(.white)
            }
        }
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        .accessibilityHidden(true)
    }
}

/// The big glass button at the bottom of a screen: full width, large, in the accent color.
struct AmberActionButton: View {
    let title: LocalizedStringKey
    let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button {
            action()
        } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
    }
}

extension LinearGradient {
    /// The app icon's flame: ember at the bottom rising to crimson at the top.
    static let amberFlame = LinearGradient(colors: [.amberEmber, .amberCrimson], startPoint: .bottom, endPoint: .top)
}

extension View {
    /// Puts this content on one of Amber's Liquid Glass cards, filling the width it's given.
    func amberCard() -> some View {
        padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

#Preview {
    ZStack {
        AmberBackground()
        VStack(spacing: 16) {
            Text(verbatim: "DEC '26🔥").font(.largeTitle.bold()).amberCard()
            Text(verbatim: "12 of 14 songs").amberCard()
            // An empty action is enough for a preview. "Continue" is already in the String
            // Catalog, so the preview doesn't add a new string.
            AmberActionButton("Continue") {}
            AmberActionButton("Continue") {}
                .disabled(true)
        }
        .padding()
    }
}
