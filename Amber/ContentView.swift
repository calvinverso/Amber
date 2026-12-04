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
                // Placeholder cards until Home arrives (VRS-673).
                VStack(spacing: 16) {
                    Text(verbatim: "DEC '26🔥").font(.largeTitle.bold()).amberCard()
                    Text(verbatim: "12 of 14 songs").amberCard()
                }
                .padding()
            }
        }
    }
}

#Preview {
    ContentView()
}
