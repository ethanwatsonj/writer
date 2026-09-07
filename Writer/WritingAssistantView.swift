import SwiftUI
import FoundationModels

struct WritingAssistantView: View {
    let originalText: String
    let mode: AssistMode
    let onAccept: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var instruction = ""
    @State private var result = ""
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @FocusState private var isInstructionFocused: Bool

    private var model: SystemLanguageModel { .default }

    enum AssistMode: String {
        case sentence = "Sentence"
        case paragraph = "Paragraph"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rewrite \(mode.rawValue)")
                .font(.headline)

            GroupBox {
                Text(originalText)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            } label: {
                Label("Original", systemImage: "text.quote")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            switch model.availability {
            case .available:
                availableContent
            case .unavailable(.appleIntelligenceNotEnabled):
                ContentUnavailableView(
                    "Apple Intelligence Required",
                    systemImage: "apple.intelligence",
                    description: Text("Turn on Apple Intelligence in Settings to use this feature."))
            default:
                ContentUnavailableView(
                    "Not Available",
                    systemImage: "exclamationmark.triangle",
                    description: Text("This device does not support on-device language models."))
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding()
        .frame(minWidth: 450, minHeight: 250)
        .onAppear { isInstructionFocused = true }
    }

    @ViewBuilder
    private var availableContent: some View {
        TextField("How should this be rewritten?", text: $instruction)
            .textFieldStyle(.roundedBorder)
            .focused($isInstructionFocused)
            .onSubmit { generate() }

        if !result.isEmpty || isGenerating {
            GroupBox {
                if isGenerating && result.isEmpty {
                    ProgressView("Generating...")
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                } else {
                    Text(result)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            } label: {
                Label("Suggestion", systemImage: "sparkles")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }

        if let errorMessage {
            Label(errorMessage, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .font(.caption)
        }

        HStack {
            Spacer()

            if result.isEmpty {
                Button("Generate") { generate() }
                    .disabled(instruction.isEmpty || isGenerating)
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Retry") { generate() }
                    .disabled(instruction.isEmpty || isGenerating)

                Button("Accept") {
                    onAccept(result)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func generate() {
        guard !instruction.isEmpty else { return }
        isGenerating = true
        result = ""
        errorMessage = nil

        Task {
            do {
                let session = LanguageModelSession(instructions: """
                    You are a writing assistant. Rewrite the given text according to the user's \
                    instruction. Respond with ONLY the rewritten text. No explanations, preambles, \
                    or commentary. Preserve the original language and tone unless instructed otherwise.
                    """)

                let prompt = """
                    Text to rewrite:
                    \(originalText)

                    Instruction: \(instruction)
                    """

                let response = try await session.respond(to: prompt)
                result = response.content
            } catch {
                errorMessage = error.localizedDescription
            }
            isGenerating = false
        }
    }
}
