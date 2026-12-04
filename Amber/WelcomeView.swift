import SwiftUI

/// The first screen: what Amber is, and the one thing to do, sign in with Spotify.
struct WelcomeView: View {
    let signIn: () -> Void

    /// Grows with the text size, like the title next to it.
    @ScaledMetric(relativeTo: .largeTitle) private var markSize = 96.0

    var body: some View {
        // At least as tall as the screen, so the intro sits in the middle and the button at
        // the bottom; at the largest text sizes the whole screen scrolls instead of overlapping.
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 0)
                    intro
                    Spacer(minLength: 0)
                    actions
                }
                .frame(maxWidth: 480)
                .padding()
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var intro: some View {
        VStack(spacing: 16) {
            AmberMark()
                .frame(width: markSize, height: markSize)
            Text("Amber")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Tend the flame by expressing your emotions through a single song per day")
                .font(.headline)
                .multilineTextAlignment(.center)
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                signIn()
            } label: {
                Text("Sign in with Spotify")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)

            Text("Amber only reads your playlists. It never plays or changes them.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

#Preview {
    ZStack {
        AmberBackground()
        WelcomeView {}
    }
}
