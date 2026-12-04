import SwiftUI

/// Asks for the other Person's name. Spotify no longer shares other people's profiles, so it's
/// typed once on each phone.
struct NamePromptView: View {
    let save: (String) -> Void

    @State private var name = ""
    @FocusState private var isFieldFocused: Bool

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        OnboardingScreen {
            question
        } actions: {
            continueButton
        }
        // The keyboard opens right away: typing the name is the only thing to do here.
        .onAppear { isFieldFocused = true }
    }

    private var question: some View {
        VStack(spacing: 16) {
            Text("Who's in it with you?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Their name shows next to their songs. Spotify doesn't share it, so type it once here.")
                .font(.headline)
                .multilineTextAlignment(.center)

            TextField("Their name", text: $name, prompt: Text("your baby"))
                .font(.title3)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .focused($isFieldFocused)
                .onSubmit { saveIfNamed() }
                .padding()
                .glassEffect(.regular, in: .rect(cornerRadius: 16))
        }
    }

    private var continueButton: some View {
        Button {
            saveIfNamed()
        } label: {
            Text("Continue")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .disabled(trimmedName.isEmpty)
    }

    private func saveIfNamed() {
        guard !trimmedName.isEmpty else { return }
        save(trimmedName)
    }
}

#Preview {
    ZStack {
        AmberBackground()
        NamePromptView { _ in }
    }
}
