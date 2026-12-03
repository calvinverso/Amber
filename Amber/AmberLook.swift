import SwiftUI

/// Amber's backdrop: a slow amber blob, royal red over black in dark mode and over warm
/// cream in light mode. It holds the whole app; Liquid Glass cards float above it.
struct AmberBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // The timeline pauses with Reduce Motion, which leaves the blob still.
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            MeshGradient(width: 3, height: 3, points: points(at: time), colors: colors)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// The 3×3 mesh. The corners stay put; the inner points drift on slow, out-of-step
    /// waves, so the blob breathes without ever looping in an obvious way.
    private func points(at time: TimeInterval) -> [SIMD2<Float>] {
        func drift(_ speed: Double, _ amount: Float) -> Float {
            Float(sin(time * speed)) * amount
        }
        return [
            [0, 0], [0.5 + drift(0.11, 0.2), 0], [1, 0],
            [0, 0.45 + drift(0.07, 0.15)], [0.5 + drift(0.09, 0.15), 0.5 + drift(0.13, 0.15)], [1, 0.55 + drift(0.08, 0.15)],
            [0, 1], [0.5 + drift(0.06, 0.2), 1], [1, 1],
        ]
    }

    private var colors: [Color] {
        let edge: Color = colorScheme == .dark ? .black : Color(red: 1, green: 0.95, blue: 0.92)
        let glow: Color = colorScheme == .dark ? Color(red: 0.55, green: 0.04, blue: 0.08) : Color(red: 0.98, green: 0.72, blue: 0.68)
        let core: Color = colorScheme == .dark ? Color(red: 0.85, green: 0.22, blue: 0.08) : Color(red: 0.95, green: 0.45, blue: 0.35)
        return [
            edge, glow, edge,
            glow, core, edge,
            edge, glow, edge,
        ]
    }
}

extension View {
    /// Puts this content on one of Amber's Liquid Glass cards, filling the width it's given.
    func amberCard() -> some View {
        padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

#Preview("Dark") {
    ZStack {
        AmberBackground()
        VStack(spacing: 16) {
            Text("DEC '26🔥").font(.largeTitle.bold()).amberCard()
            Text("12 of 14 songs").amberCard()
        }
        .padding()
    }
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ZStack {
        AmberBackground()
        VStack(spacing: 16) {
            Text("DEC '26🔥").font(.largeTitle.bold()).amberCard()
            Text("12 of 14 songs").amberCard()
        }
        .padding()
    }
    .preferredColorScheme(.light)
}
