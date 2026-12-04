import SwiftUI

/// Home: this month's playlist, the two People and the Streak, in one scrolling stack.
struct HomeView: View {
    let model: AmberModel

    var body: some View {
        NavigationStack {
            ScrollView {
                // Placeholder cards until the bento arrives.
                VStack(spacing: 16) {
                    Text(verbatim: "DEC '26🔥").font(.largeTitle.bold()).amberCard()
                    Text(verbatim: "12 of 14 songs").amberCard()
                }
                .frame(maxWidth: 720)
                .padding()
                .frame(maxWidth: .infinity)
            }
            // The large title shrinks into the bar as Home scrolls.
            .navigationTitle("Amber")
            .navigationBarTitleDisplayMode(.large)
            .background { AmberBackground() }
        }
    }
}

#Preview {
    let model = AmberModel()
    model.signIn()
    return HomeView(model: model)
}
