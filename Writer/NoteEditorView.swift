import SwiftUI

struct NoteEditorView: View {
    @Bindable var note: Note
    @State private var selection: TextSelection?
    @FocusState private var isContentFocused: Bool

    @State private var showAssist = false
    @State private var assistMode: WritingAssistantView.AssistMode = .sentence
    @State private var assistOriginalText = ""
    @State private var assistRange: Range<String.Index>?

    private var wordCount: Int {
        note.content.split { $0.isWhitespace || $0.isNewline }.count
    }

    private var characterCount: Int {
        note.content.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("Title", text: $note.title)
                .font(.system(size: 28, weight: .bold))
                .textFieldStyle(.plain)
                .padding(.horizontal)
                .padding(.top)

            Text(note.modifiedAt, format: .dateTime.month(.wide).day().year().hour().minute())
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.top, 4)

            Divider()
                .padding(.vertical, 8)

            TextEditor(text: $note.content, selection: $selection)
                .font(.body)
                .focused($isContentFocused)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 12)

            Divider()

            HStack {
                Text("\(wordCount) words")
                Text("\u{00B7}")
                Text("\(characterCount) characters")
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
        .onChange(of: note.content) {
            note.modifiedAt = .now
        }
        .onChange(of: note.title) {
            note.modifiedAt = .now
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem {
                Button {
                    note.isPinned.toggle()
                } label: {
                    Label(note.isPinned ? "Unpin" : "Pin",
                          systemImage: note.isPinned ? "pin.fill" : "pin")
                }
            }

            ToolbarItem {
                Button {
                    triggerAssist(.sentence)
                } label: {
                    Label("Rewrite Sentence", systemImage: "text.bubble")
                }
                .keyboardShortcut("s", modifiers: .option)
            }

            ToolbarItem {
                Button {
                    triggerAssist(.paragraph)
                } label: {
                    Label("Rewrite Paragraph", systemImage: "text.alignleft")
                }
                .keyboardShortcut("p", modifiers: .option)
            }
        }
        .sheet(isPresented: $showAssist) {
            WritingAssistantView(
                originalText: assistOriginalText,
                mode: assistMode,
                onAccept: { newText in
                    if let range = assistRange {
                        note.content.replaceSubrange(range, with: newText)
                    }
                }
            )
        }
    }

    private func triggerAssist(_ mode: WritingAssistantView.AssistMode) {
        guard let index = cursorIndex(from: selection) else { return }

        let extracted: (text: String, range: Range<String.Index>)?
        switch mode {
        case .sentence:
            extracted = extractSentence(from: note.content, at: index)
        case .paragraph:
            extracted = extractParagraph(from: note.content, at: index)
        }

        guard let extracted else { return }

        assistMode = mode
        assistOriginalText = extracted.text
        assistRange = extracted.range
        showAssist = true
    }

    private func cursorIndex(from selection: TextSelection?) -> String.Index? {
        guard let selection else { return nil }
        switch selection.indices {
        case .selection(let range):
            return range.lowerBound
        case .multiSelection(let rangeSet):
            return rangeSet.ranges.first?.lowerBound
        @unknown default:
            return nil
        }
    }

    private func extractSentence(from text: String, at index: String.Index) -> (text: String, range: Range<String.Index>)? {
        guard !text.isEmpty else { return nil }
        let clamped = min(index, text.endIndex)
        var result: (text: String, range: Range<String.Index>)?
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .bySentences) { substring, range, _, stop in
            if range.contains(clamped) || range.upperBound == clamped {
                result = (substring ?? String(text[range]), range)
                stop = true
            }
        }
        return result
    }

    private func extractParagraph(from text: String, at index: String.Index) -> (text: String, range: Range<String.Index>)? {
        guard !text.isEmpty else { return nil }
        let clamped = min(index, text.endIndex)
        var result: (text: String, range: Range<String.Index>)?
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .byParagraphs) { substring, range, _, stop in
            if range.contains(clamped) || range.upperBound == clamped {
                result = (substring ?? String(text[range]), range)
                stop = true
            }
        }
        return result
    }
}
