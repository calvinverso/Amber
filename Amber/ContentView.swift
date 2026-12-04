import SwiftUI

/// Shows the screen `AmberModel` is on, over the amber background.
struct ContentView: View {
    @State private var model = AmberModel()

    var body: some View {
        ZStack {
            AmberBackground()
            switch model.screen {
            case .welcome:
                WelcomeView(signIn: model.signIn)
            case .namePrompt:
                NamePromptView(save: model.saveOtherPersonName)
            case .home:
                HomeView(model: model)
            }
        }
    }
}

#Preview {
    ContentView()
}
