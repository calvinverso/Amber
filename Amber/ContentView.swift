import AuthenticationServices
import SwiftUI

/// Shows the screen `AmberModel` is on, over the amber background, and fetches from Spotify
/// on launch and whenever Amber comes back to the foreground.
struct ContentView: View {
    @State private var model: AmberModel

    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @Environment(\.scenePhase) private var scenePhase

    init(model: AmberModel = AmberModel(spotify: SpotifyWebAPI(store: KeychainTokenStore()))) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            AmberBackground()
            switch model.screen {
            case .welcome:
                WelcomeView(signInFailed: model.signInFailed) {
                    Task { await signIn() }
                }
            case .namePrompt:
                NamePromptView { name in
                    model.saveOtherPersonName(name)
                }
            case .home:
                HomeView(model: model)
            }
        }
        .task {
            await model.start()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await model.refresh() }
            }
        }
    }

    /// Opens Spotify's sign-in page in a secure browser sheet; Spotify sends Amber back to its
    /// redirect URI, which the sheet catches.
    private func signIn() async {
        await model.signIn { url in
            do {
                return try await webAuthenticationSession.authenticate(
                    using: url, callback: .customScheme(SpotifyWebAPI.callbackScheme),
                    preferredBrowserSession: nil, additionalHeaderFields: [:])
            } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
                // Closing the sheet isn't a failure.
                throw CancellationError()
            }
        }
    }
}

#Preview {
    ContentView(model: .preview())
}
