import SwiftUI

extension ShapeStyle where Self == Color {
    /// Тёмный бирюзовый (#0F766E): контраст с белым фоном около 5,4 : 1.
    /// Заменяет системный .teal, у которого на белом фоне контраст ниже 4,5 : 1 (замечание доступности из Занятия 13).
    /// Объявлен через ShapeStyle, чтобы работала короткая запись .habitTeal в foregroundStyle и tint.
    static var habitTeal: Color {
        Color(red: 15 / 255, green: 118 / 255, blue: 110 / 255)
    }
}
