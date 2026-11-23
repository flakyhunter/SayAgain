import SayAgainKit
import SwiftUI

/// Card on the home screen that opens a course.
struct CourseCard: View {
    let course: Course
    let passed: Int

    var body: some View {
        HStack(spacing: 16) {
            CoursePhoto(name: course.photo, symbol: course.symbol, colors: course.gradient)
            VStack(alignment: .leading, spacing: 6) {
                Text(course.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                RussianLine(text: course.titleRu)
                Text(Self.progressText(passed: passed, total: course.lessons.count))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(passed), total: Double(max(course.lessons.count, 1)))
                    .tint(QuestionCategory.agedCare.tint)
                    .scaleEffect(y: 0.8, anchor: .center)
            }
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
        .contentShape(.rect(cornerRadius: 22))
    }

    static func progressText(passed: Int, total: Int) -> String {
        let lessons = "\(total) \(total == 1 ? "lesson" : "lessons")"
        return passed == 0 ? lessons : "\(passed) of \(lessons) passed"
    }
}

/// A tall portrait tile: a course is the main thing on the home screen, so its picture is bigger
/// than the square category icons.
private struct CoursePhoto: View {
    /// Asset name. Without a photo the tile shows the symbol on a gradient.
    let name: String?
    let symbol: String
    let colors: [Color]
    static let size = CGSize(width: 84, height: 112)

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        picture
            .frame(width: Self.size.width, height: Self.size.height)
            .clipShape(shape)
            .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.2), .clear], startPoint: .top, endPoint: .center)))
            .overlay(shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                lineWidth: 1
            ))
            .shadow(color: QuestionCategory.agedCare.tint.opacity(0.35), radius: 10, y: 5)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var picture: some View {
        if let name {
            Image(name).resizable().scaledToFill()
        } else {
            ZStack {
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: symbol)
                    .font(.system(size: 38, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .white.opacity(0.65))
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1.5)
            }
        }
    }
}

extension Course {
    /// Photo for the course card, if the course has one.
    var photo: String? {
        switch id {
        case Course.agedCareVolunteerID: "AgedCareCourse"
        case Course.careSkillsID: "CareSkillsCourse"
        case Course.dementiaID: "DementiaCourse"
        case Course.coreTopicsID: "CoreTopicsCourse"
        default: nil
        }
    }

    var symbol: String {
        switch id {
        case Course.careSkillsID: "hands.and.sparkles.fill"
        case Course.dementiaID: "brain.head.profile"
        case Course.coreTopicsID: "checkmark.shield.fill"
        default: "book.fill"
        }
    }

    /// Tile colours for courses without a photo, light top-left to deep bottom-right.
    var gradient: [Color] {
        switch id {
        case Course.dementiaID: [Color(red: 0.70, green: 0.56, blue: 0.98), Color(red: 0.38, green: 0.24, blue: 0.72)]
        case Course.coreTopicsID: [Color(red: 0.45, green: 0.80, blue: 0.50), Color(red: 0.10, green: 0.50, blue: 0.30)]
        default: [Color(red: 0.36, green: 0.80, blue: 0.72), Color(red: 0.05, green: 0.45, blue: 0.50)]
        }
    }
}

/// The list of lessons. A lesson opens when the previous check is passed.
struct CourseView: View {
    let environment: AppEnvironment
    let course: Course
    @State private var open: Lesson?
    /// Bumped when a lesson closes, so locks and scores are read again.
    @State private var version = 0
    @State private var confirmingReset = false

    private var store: CourseProgressStore { environment.courseStore }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                VStack(spacing: 12) {
                    ForEach(course.lessons) { lesson in
                        row(lesson)
                    }
                }
                if let credits = course.credits {
                    Text(credits)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier(A11yID.Course.credits)
                }
            }
            .padding(20)
        }
        .accessibilityIdentifier(A11yID.Course.list)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(course.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if version >= 0, course.passedCount(store: store) > 0 || course.lessons.contains(where: { store.bestScore(for: $0.id) != nil }) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Start over", systemImage: "arrow.counterclockwise") { confirmingReset = true }
                        .accessibilityIdentifier(A11yID.Course.resetButton)
                }
            }
        }
        .confirmationDialog("Start the course over?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("Start over", role: .destructive) {
                course.resetProgress(store: store)
                version += 1
            }
        } message: {
            Text("All lessons except the first one lock again.")
        }
        .navigationDestination(item: $open) { lesson in
            LessonView(
                model: environment.makeLesson(lesson, in: course),
                onDone: { open = nil },
                onNextLesson: { next in open = next }
            )
            .id(lesson.id)
        }
        .onChange(of: open) { version += 1 }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(course.subtitle)
                .font(.title3.bold())
            RussianLine(text: course.titleRu)
            Text("Words, a dialogue, practice and a short check in every lesson. Pass the check to open the next one.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            RussianLine(text: "В каждом уроке слова, диалог, практика и короткая проверка. Сдайте проверку, чтобы открыть следующий урок.")
        }
    }

    private func row(_ lesson: Lesson) -> some View {
        let unlocked = version >= 0 && course.isUnlocked(lesson, store: store)
        let passed = course.isPassed(lesson, store: store)
        let best = store.bestScore(for: lesson.id)
        return Button {
            open = lesson
        } label: {
            HStack(spacing: 14) {
                Text("\(lesson.number)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(unlocked ? .white : .secondary)
                    .frame(width: 40, height: 40)
                    .background(
                        unlocked ? AnyShapeStyle(passed ? Theme.success : Theme.ocean) : AnyShapeStyle(Color(.tertiarySystemFill)),
                        in: .circle
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(lesson.title)
                        .font(.headline)
                        .foregroundStyle(unlocked ? .primary : .secondary)
                    RussianLine(text: lesson.titleRu)
                    if let best {
                        Text(passed ? "Passed, best \(best)%" : "Best \(best)%, need \(lesson.passPercent)%")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(passed ? Theme.success : Theme.sunset)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: unlocked ? (passed ? "checkmark.circle.fill" : "chevron.right") : "lock.fill")
                    .foregroundStyle(passed ? Theme.success : Color.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lesson \(lesson.number), \(lesson.title)")
        .accessibilityValue(Self.statusText(unlocked: unlocked, passed: passed, best: best))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(A11yID.Course.lessonRow(lesson.number))
    }

    static func statusText(unlocked: Bool, passed: Bool, best: Int?) -> String {
        if !unlocked { return "Locked" }
        if passed { return "Passed" }
        if let best { return "Best \(best)%" }
        return "Not started"
    }
}
