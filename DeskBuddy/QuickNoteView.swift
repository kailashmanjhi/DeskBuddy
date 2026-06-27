import SwiftUI

struct QuickNoteView: View {
    let notesManager: NotesManager
    let onSave: () -> Void
    let onCancel: () -> Void

    @State private var noteText = ""
    @State private var message: String?
    @FocusState private var noteEditorFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            TextEditor(text: $noteText)
                .font(.system(size: 13))
                .scrollContentBackground(.hidden)
                .padding(6)
                .frame(height: 130)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .focused($noteEditorFocused)

            if let message {
                Text(message)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .transition(.opacity)
            }

            HStack(spacing: 8) {
                Spacer()

                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.plain)
                .focusable(false)

                Button("Save") {
                    save()
                }
                .keyboardShortcut(.return, modifiers: .command)
                .buttonStyle(.borderedProminent)
                .focusable(false)
            }
        }
        .padding(14)
        .frame(width: 292)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            noteEditorFocused = true
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "note.text")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)

            VStack(alignment: .leading, spacing: 1) {
                Text("Quick Note")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))

                Text("Saved locally")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private func save() {
        do {
            guard try notesManager.saveQuickNote(noteText) != nil else {
                withAnimation(.easeInOut(duration: 0.16)) {
                    message = "Write something first."
                }
                return
            }

            onSave()
        } catch {
            withAnimation(.easeInOut(duration: 0.16)) {
                message = error.localizedDescription
            }
        }
    }
}
