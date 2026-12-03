import SwiftUI

struct ContentView: View {
    var body: some View {
        // Placeholder cards until the real screens arrive.
        ZStack {
            AmberBackground()
            VStack(spacing: 16) {
                Text(verbatim: "DEC '26🔥").font(.largeTitle.bold()).amberCard()
                Text(verbatim: "12 of 14 songs").amberCard()
            }
            .padding()
        }
    }
}

#Preview {
    ContentView()
}
