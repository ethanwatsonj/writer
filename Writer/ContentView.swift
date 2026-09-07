import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.modifiedAt, order: .reverse) private var notes: [Note]
    @State private var selectedNote: Note?
    @State private var searchText = ""

    private var filteredNotes: [Note] {
        if searchText.isEmpty { return notes }
        return notes.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.content.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var pinnedNotes: [Note] {
        filteredNotes.filter { $0.isPinned }
    }

    private var unpinnedNotes: [Note] {
        filteredNotes.filter { !$0.isPinned }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedNote) {
                if !pinnedNotes.isEmpty {
                    Section("Pinned") {
                        ForEach(pinnedNotes) { note in
                            noteRow(note)
                        }
                    }
                }

                Section(pinnedNotes.isEmpty ? "Notes" : "All Notes") {
                    ForEach(unpinnedNotes) { note in
                        noteRow(note)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search notes")
            .navigationTitle("Writer")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
                #endif
                ToolbarItem {
                    Button(action: createNote) {
                        Label("New Note", systemImage: "square.and.pencil")
                    }
                    .keyboardShortcut("n", modifiers: .command)
                }
            }
            .overlay {
                if notes.isEmpty {
                    ContentUnavailableView {
                        Label("No Notes", systemImage: "note.text")
                    } description: {
                        Text("Tap the button above to create your first note.")
                    }
                }
            }
        } detail: {
            if let selectedNote {
                NoteEditorView(note: selectedNote)
            } else {
                ContentUnavailableView("No Note Selected",
                    systemImage: "note.text",
                    description: Text("Select a note or create a new one."))
            }
        }
    }

    @ViewBuilder
    private func noteRow(_ note: Note) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(note.title.isEmpty ? "Untitled" : note.title)
                .font(.headline)
                .lineLimit(1)

            HStack(spacing: 4) {
                Text(note.modifiedAt, format: .dateTime.month(.abbreviated).day())
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(note.content.isEmpty ? "No content" : note.content)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
        .tag(note)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                deleteNote(note)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading) {
            Button {
                note.isPinned.toggle()
            } label: {
                Label(note.isPinned ? "Unpin" : "Pin",
                      systemImage: note.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
        .contextMenu {
            Button {
                note.isPinned.toggle()
            } label: {
                Label(note.isPinned ? "Unpin" : "Pin",
                      systemImage: note.isPinned ? "pin.slash" : "pin")
            }
            Divider()
            Button(role: .destructive) {
                deleteNote(note)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func createNote() {
        withAnimation {
            let note = Note()
            modelContext.insert(note)
            selectedNote = note
        }
    }

    private func deleteNote(_ note: Note) {
        withAnimation {
            if selectedNote == note {
                selectedNote = nil
            }
            modelContext.delete(note)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Note.self, inMemory: true)
}
