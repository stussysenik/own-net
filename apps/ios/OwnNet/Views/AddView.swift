import SwiftUI

// MARK: - Add View
// Quick-save UI: paste a URL, type a note, or add an image.
// Uses the existing Vercel API for enrichment during Phase 1.

struct AddView: View {
    @State private var urlText = ""
    @State private var noteText = ""
    @State private var selectedTab = 0  // 0 = URL, 1 = Note
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var showSuccess = false

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.section) {
                // Tab picker
                Picker("Type", selection: $selectedTab) {
                    Text("Link").tag(0)
                    Text("Note").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.xl)

                // Input area
                if selectedTab == 0 {
                    urlInput
                } else {
                    noteInput
                }

                // Error message
                if let error = saveError {
                    Text(error)
                        .font(.system(size: TypographyScale.label))
                        .foregroundStyle(.red)
                        .padding(.horizontal, Spacing.xl)
                }

                Spacer()
            }
            .padding(.top, Spacing.xl)
            .navigationTitle("Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave || isSaving)
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
        }
    }

    // MARK: - URL Input

    private var urlInput: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            TextField("Paste a URL...", text: $urlText)
                .textFieldStyle(.plain)
                .keyboardType(.URL)
                .textContentType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(Spacing.lg)
                .background(Color.gray.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))

            Text("The link will be analyzed, enriched, and saved automatically")
                .font(.system(size: TypographyScale.label))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Spacing.xl)
        .onAppear { pasteFromClipboard() }
    }

    // MARK: - Note Input

    private var noteInput: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            TextEditor(text: $noteText)
                .font(.system(size: TypographyScale.body))
                .frame(minHeight: 150)
                .scrollContentBackground(.hidden)
                .padding(Spacing.lg)
                .background(Color.gray.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))

            Text("Notes are saved as text cards in your mind")
                .font(.system(size: TypographyScale.label))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Spacing.xl)
    }

    // MARK: - Success Overlay

    private var successOverlay: some View {
        VStack(spacing: Spacing.xl) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("Saved!")
                .font(.system(size: TypographyScale.title, weight: .medium))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                dismiss()
            }
        }
    }

    // MARK: - Logic

    private var canSave: Bool {
        selectedTab == 0 ? !urlText.trimmingCharacters(in: .whitespaces).isEmpty
                         : !noteText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func save() {
        guard canSave else { return }
        isSaving = true
        saveError = nil

        Task {
            do {
                if selectedTab == 0 {
                    _ = try await APIService.shared.saveURL(urlText.trimmingCharacters(in: .whitespaces))
                } else {
                    _ = try await APIService.shared.saveNote(content: noteText.trimmingCharacters(in: .whitespaces))
                }
                showSuccess = true
            } catch {
                saveError = error.localizedDescription
            }
            isSaving = false
        }
    }

    private func pasteFromClipboard() {
        if let clipboard = UIPasteboard.general.string,
           clipboard.hasPrefix("http") {
            urlText = clipboard
        }
    }
}
