import SwiftUI

/// Settings, opened from Home: the other Person's name and Sign out.
struct SettingsView: View {
    let model: AmberModel

    @Environment(\.dismiss) private var dismiss
    /// The name as it's being edited; saved only when Done is tapped.
    @State private var name: String
    @State private var isConfirmingSignOut = false

    init(model: AmberModel) {
        self.model = model
        _name = State(initialValue: model.otherPersonName)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Their name", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit { saveIfNamed() }
                } header: {
                    Text("Listening partner")
                } footer: {
                    Text("Their name shows next to their songs. It's kept on this phone only.")
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        isConfirmingSignOut = true
                    }
                    .confirmationDialog("Sign out of Spotify?", isPresented: $isConfirmingSignOut,
                                        titleVisibility: .visible) {
                        Button("Sign Out", role: .destructive) {
                            dismiss()
                            model.signOut()
                        }
                    } message: {
                        Text("Your listening partner's name stays on this phone.")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    // Greyed out while empty, so the name can't be erased by accident.
                    Button(role: .confirm) {
                        saveIfNamed()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private func saveIfNamed() {
        guard !trimmedName.isEmpty else { return }
        model.saveOtherPersonName(trimmedName)
        dismiss()
    }
}

#Preview {
    let model = AmberModel(defaults: UserDefaults(suiteName: "SettingsPreview")!)
    model.signIn()
    model.saveOtherPersonName("Your baby")
    return SettingsView(model: model)
}
