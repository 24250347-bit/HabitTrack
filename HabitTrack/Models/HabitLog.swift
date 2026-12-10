import Foundation
import SwiftData

/// Событие выполнения привычки. Прогресс за 14 дней рассчитывается из этих записей.
@Model
final class HabitLog {
    var id: UUID
    var habitID: UUID
    /// Снимок названия нужен, чтобы запись истории оставалась читаемой.
    var habitTitle: String
    var date: Date
    /// Допустимые значения MVP: "minimum" и "full". В дальнейшем — missed/rescheduled.
    var kind: String

    init(
        id: UUID = UUID(),
        habitID: UUID,
        habitTitle: String,
        date: Date = .now,
        kind: String
    ) {
        self.id = id
        self.habitID = habitID
        self.habitTitle = habitTitle
        self.date = date
        self.kind = kind
    }
}

/// Тип отметки. В хранилище записывается rawValue, чтобы схема данных из Занятия 12 не менялась.
enum CompletionKind: String {
    case full
    case minimum
}

extension HabitLog {
    var isCompletion: Bool {
        kind == CompletionKind.full.rawValue || kind == CompletionKind.minimum.rawValue
    }
}

/// Общие расчёты прогресса. Раньше они были продублированы в двух экранах (замечание из Занятия 12).
enum HabitProgress {
    /// Число уникальных календарных дней с отметкой за последние 14 дней, включая сегодня.
    static func completedDaysLast14(_ logs: [HabitLog], calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: .now)
        let firstDay = calendar.date(byAdding: .day, value: -13, to: today) ?? today
        let dates = logs
            .filter { $0.isCompletion && $0.date >= firstDay && $0.date <= .now }
            .map { calendar.startOfDay(for: $0.date) }
        return Set(dates).count
    }

    /// Отметка за сегодня, если она уже есть.
    static func todayLog(in logs: [HabitLog], calendar: Calendar = .current) -> HabitLog? {
        logs.first { $0.isCompletion && calendar.isDateInToday($0.date) }
    }

    /// Тип отметки для каждого из последних 14 дней (от самого старого к сегодняшнему); nil — нет отметки.
    static func lastFourteenDays(_ logs: [HabitLog], calendar: Calendar = .current) -> [(date: Date, kind: CompletionKind?)] {
        let today = calendar.startOfDay(for: .now)
        return (0..<14).reversed().compactMap { offset -> (date: Date, kind: CompletionKind?)? in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let dayLogs = logs.filter { $0.isCompletion && calendar.isDate($0.date, inSameDayAs: day) }
            let kind: CompletionKind?
            if dayLogs.contains(where: { $0.kind == CompletionKind.full.rawValue }) {
                kind = .full
            } else if dayLogs.isEmpty {
                kind = nil
            } else {
                kind = .minimum
            }
            return (day, kind)
        }
    }
}
