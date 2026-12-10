import Foundation
import SwiftData

/// Постоянная модель привычки. Поля формы становятся записью только после сохранения.
@Model
final class Habit {
    var id: UUID
    var title: String
    var category: String
    var normalDurationMinutes: Int
    var minimumDurationMinutes: Int
    var scheduledTime: Date
    /// Дни недели хранятся как компактная строка чисел 1...7 (1 = воскресенье, как в Calendar), разделённых запятыми.
    var weekdaysCSV: String
    var reminderEnabled: Bool
    /// Короткие шаги хранятся одной строкой, по одному шагу на строку.
    var shortStepsText: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        category: String,
        normalDurationMinutes: Int,
        minimumDurationMinutes: Int,
        scheduledTime: Date,
        weekdaysCSV: String,
        reminderEnabled: Bool,
        shortStepsText: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.normalDurationMinutes = normalDurationMinutes
        self.minimumDurationMinutes = minimumDurationMinutes
        self.scheduledTime = scheduledTime
        self.weekdaysCSV = weekdaysCSV
        self.reminderEnabled = reminderEnabled
        self.shortStepsText = shortStepsText
        self.createdAt = createdAt
    }

    /// Вычисляемые представления не дублируются в хранилище.
    var weekdays: [Int] {
        weekdaysCSV.split(separator: ",").compactMap { Int($0) }
    }

    var shortSteps: [String] {
        shortStepsText
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Запланирована ли привычка на указанный день.
    func isScheduled(on date: Date, calendar: Calendar = .current) -> Bool {
        weekdays.contains(calendar.component(.weekday, from: date))
    }

    /// Дни расписания по-русски, начиная с понедельника.
    var weekdaysDescription: String {
        let order: [(Int, String)] = [(2, "Пн"), (3, "Вт"), (4, "Ср"), (5, "Чт"), (6, "Пт"), (7, "Сб"), (1, "Вс")]
        let selected = Set(weekdays)
        if selected.count == 7 { return "каждый день" }
        return order.filter { selected.contains($0.0) }.map { $0.1 }.joined(separator: ", ")
    }

    static func samples() -> [Habit] {
        let calendar = Calendar.current
        func time(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
        }
        return [
            Habit(
                title: "Утренняя зарядка", category: "Здоровье",
                normalDurationMinutes: 10, minimumDurationMinutes: 2,
                scheduledTime: time(7, 30), weekdaysCSV: "2,4,6",
                reminderEnabled: true,
                shortStepsText: "Разминка\n5 приседаний\nРастяжка"
            ),
            Habit(
                title: "Английский после работы", category: "Обучение",
                normalDurationMinutes: 25, minimumDurationMinutes: 5,
                scheduledTime: time(19, 0), weekdaysCSV: "2,3,5",
                reminderEnabled: true,
                shortStepsText: "Повторить 5 слов\nПроизнести 3 фразы"
            ),
            Habit(
                title: "Чтение перед сном", category: "Саморазвитие",
                normalDurationMinutes: 20, minimumDurationMinutes: 5,
                scheduledTime: time(22, 0), weekdaysCSV: "3,4,7,1",
                reminderEnabled: false,
                shortStepsText: "Открыть книгу\nПрочитать 2 страницы"
            ),
            Habit(
                title: "Вечерняя прогулка", category: "Активность",
                normalDurationMinutes: 30, minimumDurationMinutes: 10,
                scheduledTime: time(18, 30), weekdaysCSV: "2,4,6,1",
                reminderEnabled: false,
                shortStepsText: "Выйти на улицу\nПройти короткий маршрут"
            )
        ]
    }
}
