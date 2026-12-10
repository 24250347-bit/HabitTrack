import SwiftUI
import SwiftData

struct TodayListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.createdAt, order: .reverse) private var habits: [Habit]
    @Query(sort: \HabitLog.date, order: .reverse) private var logs: [HabitLog]
    @State private var isShowingAddHabit = false
    @State private var showOtherHabits = false
    @State private var seedError: String?

    /// Привычки по расписанию на сегодня (раньше показывались все подряд — замечание из Занятия 12).
    private var todayHabits: [Habit] {
        habits.filter { $0.isScheduled(on: .now) }
    }

    private var otherHabits: [Habit] {
        habits.filter { !$0.isScheduled(on: .now) }
    }

    private var completedDaysLast14: Int {
        HabitProgress.completedDaysLast14(logs)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("По расписанию сегодня") {
                    if habits.isEmpty {
                        ContentUnavailableView(
                            "Пока нет привычек",
                            systemImage: "leaf",
                            description: Text("Нажмите «Добавить», чтобы создать первую привычку.")
                        )
                    } else if todayHabits.isEmpty {
                        Text("На сегодня привычек нет.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(todayHabits) { habit in
                            habitLink(habit)
                        }
                    }
                }

                if !otherHabits.isEmpty {
                    Section {
                        if showOtherHabits {
                            ForEach(otherHabits) { habit in
                                habitLink(habit)
                            }
                        }
                    } header: {
                        HStack {
                            Text("Другие привычки (\(otherHabits.count))")
                            Spacer()
                            Button(showOtherHabits ? "Скрыть" : "Показать") {
                                showOtherHabits.toggle()
                            }
                            .font(.subheadline)
                            .textCase(nil)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                        }
                    }
                }

                Section("Прогресс") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(completedDaysLast14) из 14 дней")
                            .font(.title2.weight(.bold))
                        ProgressView(value: Double(completedDaysLast14), total: 14)
                            .tint(.habitTeal)
                            .accessibilityLabel("Прогресс за 14 дней")
                            .accessibilityValue("\(completedDaysLast14) из 14 дней")
                        Text("Учитываются уникальные дни с полным или коротким выполнением любой привычки.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Сегодня")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddHabit = true
                    } label: {
                        Label("Добавить", systemImage: "plus")
                    }
                    .accessibilityHint("Открывает форму новой привычки")
                }
            }
            .sheet(isPresented: $isShowingAddHabit) {
                HabitFormView()
            }
            .task {
                seedInitialDataIfNeeded()
            }
            .alert("Ошибка подготовки данных", isPresented: Binding(
                get: { seedError != nil },
                set: { if !$0 { seedError = nil } }
            )) {
                Button("OK", role: .cancel) { seedError = nil }
            } message: {
                Text(seedError ?? "Неизвестная ошибка")
            }
        }
    }

    private func habitLink(_ habit: Habit) -> some View {
        NavigationLink {
            HabitDetailView(habit: habit)
        } label: {
            HabitRowView(
                habit: habit,
                todayKind: todayKind(habit),
                completedDays: HabitProgress.completedDaysLast14(logs.filter { $0.habitID == habit.id })
            )
        }
    }

    private func todayKind(_ habit: Habit) -> CompletionKind? {
        guard let log = HabitProgress.todayLog(in: logs.filter { $0.habitID == habit.id }) else { return nil }
        return CompletionKind(rawValue: log.kind)
    }

    /// Учебные привычки и восемь стартовых дней добавляются только при первом пустом запуске.
    private func seedInitialDataIfNeeded() {
        do {
            let existing = try modelContext.fetch(FetchDescriptor<Habit>())
            guard existing.isEmpty else { return }
            let samples = Habit.samples()
            for habit in samples {
                modelContext.insert(habit)
            }
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            for offset in 1...8 {
                guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
                modelContext.insert(HabitLog(
                    habitID: samples[0].id,
                    habitTitle: samples[0].title,
                    date: date,
                    kind: offset == 3 ? CompletionKind.minimum.rawValue : CompletionKind.full.rawValue
                ))
            }
            try modelContext.save()
        } catch {
            seedError = error.localizedDescription
        }
    }
}

private struct HabitRowView: View {
    let habit: Habit
    let todayKind: CompletionKind?
    let completedDays: Int

    private var statusText: String {
        switch todayKind {
        case .full: return "Выполнено сегодня полностью"
        case .minimum: return "Сегодня выполнена короткая версия"
        case nil: return "Сегодня ещё не выполнено"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: todayKind == nil ? "circle" : "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(todayKind == nil ? Color.secondary : Color.habitTeal)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(habit.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("\(habit.scheduledTime.formatted(date: .omitted, time: .shortened)) · \(habit.normalDurationMinutes) мин. · коротко \(habit.minimumDurationMinutes) мин.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(habit.category)
                    .font(.caption2)
                    .foregroundStyle(.habitTeal)
            }
            Spacer(minLength: 4)
            Text("\(completedDays)/14")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(habit.title), \(statusText), \(completedDays) из 14 дней")
    }
}
