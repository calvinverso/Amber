import SwiftUI

/// The layout every screen before Home shares: content in the middle, actions at the bottom.
struct OnboardingScreen<Content: View, Actions: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        // At least as tall as the screen, so the content sits in the middle and the actions at
        // the bottom; at the largest text sizes the whole screen scrolls instead of overlapping.
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 0)
                    content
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
}
