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
            Text("Who's your listening partner?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Their name shows next to their songs. Spotify doesn't share it, so type it once here.")
                .font(.headline)
                .multilineTextAlignment(.center)

            // Our own placeholder: the field draws its built-in one in a gray too faint to read,
            // whatever color it's given. VoiceOver reads the field's label, "Their name", instead.
            TextField("Their name", text: $name, prompt: Text(verbatim: ""))
                .background(alignment: .leading) {
                    if name.isEmpty {
                        Text("Your baby")
                            // Not `.secondary`, which goes dull on glass. Still dips below 3:1 in dark
                            // mode when the blob's brightest red is behind the field (see below).
                            .foregroundStyle(Color.primary.opacity(0.6))
                            .accessibilityHidden(true)
                    }
                }
                .font(.title3)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .focused($isFieldFocused)
                .onSubmit { saveIfNamed() }
                // The cursor follows the text color; crimson vanishes on the glass.
                .tint(.primary)
                .padding()
                // Clear glass on purpose (Calvin). In dark mode the placeholder can dip below 3:1
                // when the blob's brightest red drifts behind it; accepted for now, see VRS-669.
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
