import SwiftUI

/// The first screen: what Amber is, and the one thing to do, sign in with Spotify.
struct WelcomeView: View {
    let signIn: () -> Void

    /// Grows with the text size, like the title next to it.
    @ScaledMetric(relativeTo: .largeTitle) private var markSize = 96.0

    var body: some View {
        OnboardingScreen {
            intro
        } actions: {
            actions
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
                // No `.secondary` here on purpose: it fades too far over the blob (contrast audit).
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
