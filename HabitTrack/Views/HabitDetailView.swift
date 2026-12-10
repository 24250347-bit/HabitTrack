import SwiftUI
import SwiftData

struct HabitDetailView: View {
    let habit: Habit
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HabitLog.date, order: .reverse) private var allLogs: [HabitLog]
    @State private var showShortSteps = true
    @State private var confirmationMessage: String?
    @State private var saveError: String?

    /// Журнал только этой привычки (раньше прогресс считался по всем привычкам — замечание из Занятия 12).
    private var logs: [HabitLog] {
        allLogs.filter { $0.habitID == habit.id }
    }

    private var todayLog: HabitLog? {
        HabitProgress.todayLog(in: logs)
    }

    private var completedDaysLast14: Int {
        HabitProgress.completedDaysLast14(logs)
    }

    private var days: [(date: Date, kind: CompletionKind?)] {
        HabitProgress.lastFourteenDays(logs)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                shortStepsSection
                Text("Короткая версия засчитывается в прогресс. Один пропуск не обнуляет предыдущие дни.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let confirmationMessage {
                    Label(confirmationMessage, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.habitTeal)
                }
                completionButtons
                progressSection
            }
            .padding()
        }
        .navigationTitle("Привычка")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Не удалось сохранить отметку", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "Неизвестная ошибка")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(habit.category.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.habitTeal)
            Text(habit.title)
                .font(.title2.weight(.bold))
            Text("\(habit.scheduledTime.formatted(date: .omitted, time: .shortened)) · \(habit.weekdaysDescription)")
                .foregroundStyle(.secondary)
            Text("Полная версия: \(habit.normalDurationMinutes) мин. · короткая: \(habit.minimumDurationMinutes) мин.")
                .foregroundStyle(.habitTeal)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var shortStepsSection: some View {
        HStack {
            Text("Короткие шаги")
                .font(.headline)
            Spacer()
            Button(showShortSteps ? "Скрыть" : "Показать") {
                showShortSteps.toggle()
            }
            .font(.subheadline.weight(.medium))
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityLabel(showShortSteps ? "Скрыть короткие шаги" : "Показать короткие шаги")
        }
        if showShortSteps {
            VStack(spacing: 14) {
                ForEach(Array(habit.shortSteps.enumerated()), id: \.offset) { index, step in
                    HStack(spacing: 12) {
                        Text("\(index + 1)")
                            .font(.headline)
                            .foregroundStyle(.habitTeal)
                            .frame(width: 34, height: 34)
                            .background(Color.habitTeal.opacity(0.12), in: Circle())
                            .accessibilityHidden(true)
                        Text(step)
                        Spacer()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Шаг \(index + 1): \(step)")
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    /// Две кнопки вместо одной: полное выполнение больше не записывается как короткое (замечание 1 из Занятия 13).
    /// После первой отметки обе кнопки неактивны до конца дня (замечание 2 из Занятия 13).
    private var completionButtons: some View {
        VStack(spacing: 10) {
            Button {
                saveCompletion(.full)
            } label: {
                Text("Выполнено полностью")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.vertical, 6)
                    .foregroundStyle(.white)
                    .background(todayLog == nil ? Color.habitTeal : Color.gray, in: RoundedRectangle(cornerRadius: 14))
            }
            .disabled(todayLog != nil)
            .accessibilityLabel("Выполнено полностью, \(habit.normalDurationMinutes) минут")

            Button {
                saveCompletion(.minimum)
            } label: {
                Text("Отметить короткую версию")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.vertical, 6)
                    .foregroundStyle(todayLog == nil ? Color.habitTeal : Color.gray)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(todayLog == nil ? Color.habitTeal : Color.gray, lineWidth: 1.5)
                    )
            }
            .disabled(todayLog != nil)
            .accessibilityLabel("Отметить короткую версию, \(habit.minimumDurationMinutes) минут")

            if let todayLog {
                Text(todayLog.kind == CompletionKind.full.rawValue
                     ? "Сегодня: выполнено полностью"
                     : "Сегодня: короткая версия")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Прогресс за 14 дней")
                .font(.headline)
            Text("\(completedDaysLast14) из 14 дней")
                .font(.title.weight(.bold))
            ProgressView(value: Double(completedDaysLast14), total: 14)
                .tint(.habitTeal)
                .accessibilityLabel("Прогресс за 14 дней")
                .accessibilityValue("\(completedDaysLast14) из 14 дней")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
                ForEach(days.indices, id: \.self) { index in
                    let day = days[index]
                    VStack(spacing: 4) {
                        Text(day.date.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Image(systemName: symbol(for: day.kind))
                            .font(.title3)
                            .foregroundStyle(day.kind == nil ? Color.secondary : Color.habitTeal)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(day.date.formatted(date: .abbreviated, time: .omitted)): \(label(for: day.kind))")
                }
            }
            // Смысл передаётся формой значка и подписью, а не только цветом.
            HStack(spacing: 14) {
                Label("полностью", systemImage: symbol(for: .full))
                Label("коротко", systemImage: symbol(for: .minimum))
                Label("нет отметки", systemImage: symbol(for: nil))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            let fullCount = days.filter { $0.kind == .full }.count
            let shortCount = days.filter { $0.kind == .minimum }.count
            Text("Полных дней: \(fullCount) · коротких: \(shortCount). Пропуск не обнуляет прогресс.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func symbol(for kind: CompletionKind?) -> String {
        switch kind {
        case .full: return "circle.fill"
        case .minimum: return "circle.lefthalf.filled"
        case nil: return "circle"
        }
    }

    private func label(for kind: CompletionKind?) -> String {
        switch kind {
        case .full: return "выполнено полностью"
        case .minimum: return "короткая версия"
        case nil: return "нет отметки"
        }
    }

    private func saveCompletion(_ kind: CompletionKind) {
        // Защита от повторной записи за тот же календарный день.
        guard todayLog == nil else { return }
        // Сегодняшний день ещё не учтён, поэтому после отметки дней станет на один больше.
        let newCount = min(14, completedDaysLast14 + 1)
        let log = HabitLog(
            habitID: habit.id,
            habitTitle: habit.title,
            date: .now,
            kind: kind.rawValue
        )
        modelContext.insert(log)
        do {
            try modelContext.save()
            confirmationMessage = kind == .full
                ? "Полное выполнение сохранено · \(newCount) из 14 дней"
                : "Короткая версия сохранена · \(newCount) из 14 дней"
        } catch {
            modelContext.delete(log)
            saveError = error.localizedDescription
        }
    }
}
