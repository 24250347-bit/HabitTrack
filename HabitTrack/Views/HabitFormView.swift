import SwiftUI
import SwiftData

private struct WeekdayOption: Identifiable {
    let id: Int
    let title: String
    let fullName: String
}

struct HabitFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var category = "Здоровье"
    @State private var scheduledTime = Calendar.current.date(
        bySettingHour: 7, minute: 0, second: 0, of: .now
    ) ?? .now
    @State private var normalDurationMinutes = 20
    @State private var minimumDurationMinutes = 5
    @State private var selectedWeekdays: Set<Int> = [2, 3, 4, 5, 6]
    @State private var reminderEnabled = true
    @State private var shortStepsText = "Подготовить всё необходимое\nСделать небольшой шаг"
    @State private var saveError: String?

    private let categories = ["Здоровье", "Обучение", "Саморазвитие", "Активность", "Отдых"]
    private let weekdayOptions: [WeekdayOption] = [
        WeekdayOption(id: 2, title: "Пн", fullName: "Понедельник"),
        WeekdayOption(id: 3, title: "Вт", fullName: "Вторник"),
        WeekdayOption(id: 4, title: "Ср", fullName: "Среда"),
        WeekdayOption(id: 5, title: "Чт", fullName: "Четверг"),
        WeekdayOption(id: 6, title: "Пт", fullName: "Пятница"),
        WeekdayOption(id: 7, title: "Сб", fullName: "Суббота"),
        WeekdayOption(id: 1, title: "Вс", fullName: "Воскресенье")
    ]

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedTitle.isEmpty && minimumDurationMinutes <= normalDurationMinutes && !selectedWeekdays.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основная информация") {
                    TextField("Например, Плавание", text: $title)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityLabel("Название привычки")
                    Picker("Категория", selection: $category) {
                        ForEach(categories, id: \.self) { item in
                            Text(item).tag(item)
                        }
                    }
                }

                Section("Длительность") {
                    Stepper(value: $normalDurationMinutes, in: 5...120, step: 5) {
                        LabeledContent("Полная версия", value: "\(normalDurationMinutes) мин.")
                    }
                    .accessibilityValue("\(normalDurationMinutes) минут")
                    Stepper(value: $minimumDurationMinutes, in: 1...max(1, normalDurationMinutes), step: 1) {
                        LabeledContent("Короткая версия", value: "\(minimumDurationMinutes) мин.")
                    }
                    .accessibilityValue("\(minimumDurationMinutes) минут")
                }

                Section("Расписание") {
                    DatePicker("Время занятия", selection: $scheduledTime, displayedComponents: .hourAndMinute)
                    ForEach(weekdayOptions) { day in
                        Toggle(day.title, isOn: Binding(
                            get: { selectedWeekdays.contains(day.id) },
                            set: { isSelected in
                                if isSelected {
                                    selectedWeekdays.insert(day.id)
                                } else {
                                    selectedWeekdays.remove(day.id)
                                }
                            }
                        ))
                        .accessibilityLabel(day.fullName)
                        .accessibilityValue(selectedWeekdays.contains(day.id) ? "выбран" : "не выбран")
                    }
                    Toggle("Напоминание", isOn: $reminderEnabled)
                }

                Section("Короткие шаги") {
                    TextEditor(text: $shortStepsText)
                        .frame(minHeight: 90)
                        .accessibilityLabel("Короткие шаги, каждый с новой строки")
                    Text("Каждый шаг укажите с новой строки.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !canSave {
                    Section {
                        Text("Чтобы сохранить, введите название и выберите хотя бы один день.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Новая привычка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { saveHabit() }
                        .disabled(!canSave)
                }
            }
            .alert("Не удалось сохранить привычку", isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )) {
                Button("OK", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "Неизвестная ошибка")
            }
        }
    }

    private func saveHabit() {
        guard canSave else { return }
        let newHabit = Habit(
            title: trimmedTitle,
            category: category,
            normalDurationMinutes: normalDurationMinutes,
            minimumDurationMinutes: minimumDurationMinutes,
            scheduledTime: scheduledTime,
            weekdaysCSV: selectedWeekdays.sorted().map { String($0) }.joined(separator: ","),
            reminderEnabled: reminderEnabled,
            shortStepsText: shortStepsText
        )
        modelContext.insert(newHabit)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.delete(newHabit)
            saveError = error.localizedDescription
        }
    }
}
