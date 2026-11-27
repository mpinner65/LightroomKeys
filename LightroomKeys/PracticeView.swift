import SwiftUI

struct PracticeView: View {
    let shortcuts: [LightroomShortcut]
    let platform: ShortcutPlatform
    var applicationName = "Lightroom Classic"

    @Environment(\.dismiss) private var dismiss
    @State private var session: Session?

    private enum Session {
        case flashcards
        case cullAShoot
    }

    private var showsSessionPicker: Bool {
        applicationName == ShortcutApplication.lightroom.rawValue
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                practiceContent
                    .padding(20)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle(session == .cullAShoot ? "Cull a Shoot" : "\(applicationName) Practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if showsSessionPicker, session != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Sessions") { session = nil }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private var practiceContent: some View {
        switch session {
        case nil where showsSessionPicker:
            sessionPicker
        case .cullAShoot:
            WorkflowPracticeView(questions: CullAShoot.questions, platform: platform)
        case .flashcards, nil:
            if shortcuts.isEmpty {
                ContentUnavailableView("No shortcuts to practise", systemImage: "keyboard")
            } else {
                FlashcardPracticeView(shortcuts: shortcuts, platform: platform)
            }
        }
    }

    private var sessionPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose a session")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Keyboard layout: \(platform.rawValue)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            sessionButton(
                "Cull a Shoot",
                detail: "Five questions on picking, rating and comparing photos.",
                symbol: "photo.on.rectangle.angled",
                session: .cullAShoot
            )
            if !shortcuts.isEmpty {
                sessionButton(
                    "Flashcards",
                    detail: "Browse the shortcut library and reveal each answer.",
                    symbol: "rectangle.on.rectangle",
                    session: .flashcards
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sessionButton(_ title: String, detail: String, symbol: String, session: Session) -> some View {
        Button {
            self.session = session
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: symbol)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

private struct FlashcardPracticeView: View {
    let shortcuts: [LightroomShortcut]
    let platform: ShortcutPlatform

    @State private var index = 0
    @State private var isRevealed = false

    private var shortcut: LightroomShortcut { shortcuts[index] }

    var body: some View {
        VStack(spacing: 24) {
            progress
            Spacer(minLength: 10)
            quizCard
            Spacer(minLength: 10)
            controls
        }
    }

    private var progress: some View {
        VStack(spacing: 10) {
            HStack {
                Text("CARD \(index + 1) OF \(shortcuts.count)")
                Spacer()
                Text(shortcut.category.rawValue.uppercased())
                    .foregroundStyle(shortcut.category.tint)
            }
            .font(.caption2.monospaced().bold())
            ProgressView(value: Double(index + 1), total: Double(shortcuts.count))
                .tint(.cyan)
        }
    }

    private var quizCard: some View {
        VStack(spacing: 24) {
            Image(systemName: shortcut.category.symbol)
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(shortcut.category.tint)
                .frame(width: 58, height: 58)
                .background(shortcut.category.tint.opacity(0.12), in: .rect(cornerRadius: 16))
            VStack(spacing: 9) {
                Text("WHAT’S THE SHORTCUT FOR…")
                    .font(.caption2.monospaced().bold())
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Text(shortcut.action)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
            }
            Group {
                if isRevealed {
                    VStack(spacing: 10) {
                        KeyRow(keys: shortcut.displayKeys(for: platform))
                        if let note = shortcut.note {
                            Text(note).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Button("Reveal shortcut") {
                        withAnimation(.snappy) { isRevealed = true }
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                }
            }
            .frame(minHeight: 42)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color.cardBackground, in: .rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.09)) }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                index = (index - 1 + shortcuts.count) % shortcuts.count
                isRevealed = false
            } label: {
                Label("Previous", systemImage: "arrow.left")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                index = (index + 1) % shortcuts.count
                isRevealed = false
            } label: {
                Label("Next", systemImage: "arrow.right")
                    .labelStyle(.titleAndIcon)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
    }
}

private struct WorkflowQuestion: Identifiable {
    let prompt: String
    let shortcut: LightroomShortcut
    let distractors: [String]

    var id: UUID { shortcut.id }

    func answer(for platform: ShortcutPlatform) -> String {
        shortcut.displayKeys(for: platform).joined(separator: " + ")
    }

    func choices(for platform: ShortcutPlatform) -> [String] {
        (distractors + [answer(for: platform)]).shuffled()
    }
}

private enum CullAShoot {
    static let questions: [WorkflowQuestion] = [
        .init(
            prompt: "Flag the current photo as a keeper.",
            shortcut: .init(keys: ["P"], action: "Flag photo as Pick", category: .rating),
            distractors: ["X", "U", "G"]
        ),
        .init(
            prompt: "Flag an out-of-focus photo as a reject.",
            shortcut: .init(keys: ["X"], action: "Flag photo as Reject", category: .rating),
            distractors: ["P", "U", "G"]
        ),
        .init(
            prompt: "Open Compare view to inspect two selected photos side by side.",
            shortcut: .init(keys: ["C"], action: "Enter Library Compare view", category: .views),
            distractors: ["N", "E", "G"]
        ),
        .init(
            prompt: "Give the current photo a three-star rating.",
            shortcut: .init(keys: ["3"], action: "Set a three-star rating", category: .rating),
            distractors: ["2", "4", "5"]
        ),
        .init(
            prompt: "Open Survey view to see three selected photos together.",
            shortcut: .init(keys: ["N"], action: "Enter Library Survey view", category: .views),
            distractors: ["C", "E", "G"]
        )
    ]
}

private struct WorkflowPracticeRound {
    enum Response: Equatable {
        case answer(String)
        case skipped
    }

    let questions: [WorkflowQuestion]
    let platform: ShortcutPlatform

    private(set) var index = 0
    private(set) var choices: [String]
    private(set) var response: Response?
    private(set) var missed: [WorkflowQuestion] = []
    private(set) var score = 0

    var question: WorkflowQuestion? {
        questions.indices.contains(index) ? questions[index] : nil
    }

    init(questions: [WorkflowQuestion], platform: ShortcutPlatform) {
        self.questions = questions
        self.platform = platform
        choices = questions.first?.choices(for: platform) ?? []
    }

    mutating func submit(_ response: Response) {
        guard self.response == nil, let question else { return }
        self.response = response
        if response == .answer(question.answer(for: platform)) {
            score += 1
        } else {
            missed.append(question)
        }
    }

    mutating func advance() {
        guard response != nil else { return }
        index += 1
        response = nil
        choices = question?.choices(for: platform) ?? []
    }
}

private struct WorkflowPracticeView: View {
    let questions: [WorkflowQuestion]
    let platform: ShortcutPlatform
    @State private var round: WorkflowPracticeRound

    init(questions: [WorkflowQuestion], platform: ShortcutPlatform) {
        self.questions = questions
        self.platform = platform
        _round = State(initialValue: WorkflowPracticeRound(questions: questions, platform: platform))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let question = round.question {
                questionContent(question)
            } else {
                results
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func questionContent(_ question: WorkflowQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressView(
                "Question \(round.index + 1) of \(round.questions.count)",
                value: Double(round.index + 1),
                total: Double(round.questions.count)
            )
            .tint(.cyan)

            Text("Lightroom Classic · Library · \(platform.rawValue)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(question.prompt)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)

            ForEach(round.choices, id: \.self) { choice in
                Button {
                    round.submit(.answer(choice))
                } label: {
                    Text(choice)
                        .font(.headline.monospaced())
                        .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(round.response != nil)
                .accessibilityAddTraits(round.response == .answer(choice) ? .isSelected : [])
            }

            if let response = round.response {
                feedback(response, for: question)
                Button(round.index + 1 == round.questions.count ? "See results" : "Next question") {
                    round.advance()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else {
                Button("Skip question") { round.submit(.skipped) }
                    .controlSize(.large)
            }
        }
    }

    private func feedback(_ response: WorkflowPracticeRound.Response, for question: WorkflowQuestion) -> some View {
        let answer = question.answer(for: platform)
        let isCorrect = response == .answer(answer)

        return VStack(alignment: .leading, spacing: 6) {
            Label(
                isCorrect ? "Correct" : "Correct answer: \(answer)",
                systemImage: isCorrect ? "checkmark.circle.fill" : "info.circle"
            )
            .font(.headline)
            Text(question.shortcut.action)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var results: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Session complete")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text("\(round.score) of \(round.questions.count) correct")
                .font(.headline)

            if !round.missed.isEmpty {
                Text("Review missed questions")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(round.missed) { question in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(question.prompt)
                        KeyRow(keys: question.shortcut.displayKeys(for: platform))
                    }
                    .accessibilityElement(children: .combine)
                }
                Button("Retry missed questions") {
                    round = WorkflowPracticeRound(questions: round.missed, platform: platform)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Button("Start full session again") {
                round = WorkflowPracticeRound(questions: questions, platform: platform)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }
}

#Preview("Practice sessions") {
    PracticeView(shortcuts: LightroomShortcut.all, platform: .macOS)
        .preferredColorScheme(.dark)
}

#Preview("Cull a Shoot on Windows") {
    WorkflowPracticeView(questions: CullAShoot.questions, platform: .windows)
        .padding(20)
        .preferredColorScheme(.dark)
}

