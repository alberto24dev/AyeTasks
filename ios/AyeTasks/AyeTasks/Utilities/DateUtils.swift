//
//  DateUtils.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

class DateUtils {
    static let shared = DateUtils()
    
    private let isoCalendar: Calendar = {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }()
    
    private init() {}
    
    // MARK: - ISO Week Helpers
    
    func getISOWeekNumber(for date: Date) -> Int {
        return isoCalendar.component(.weekOfYear, from: date)
    }
    
    func getISOYear(for date: Date) -> Int {
        return isoCalendar.component(.yearForWeekOfYear, from: date)
    }
    
    func getStartOfISOWeek(for date: Date) -> Date {
        let weekday = isoCalendar.component(.weekday, from: date)
        let daysToSubtract = (weekday + 5) % 7
        return isoCalendar.date(byAdding: .day, value: -daysToSubtract, to: getStartOfDay(date))!
    }
    
    func getEndOfISOWeek(for date: Date) -> Date {
        let startOfWeek = getStartOfISOWeek(for: date)
        return isoCalendar.date(byAdding: .day, value: 6, to: startOfWeek)!
    }
    
    // MARK: - Scope Helpers
    
    func getStartOfDay(_ date: Date) -> Date {
        return isoCalendar.startOfDay(for: date)
    }
    
    func getEndOfDay(_ date: Date) -> Date {
        return isoCalendar.date(byAdding: .day, value: 1, to: getStartOfDay(date))!.addingTimeInterval(-1)
    }
    
    func getStartOfMonth(_ date: Date) -> Date {
        let components = isoCalendar.dateComponents([.year, .month], from: date)
        return isoCalendar.date(from: components)!
    }
    
    func getEndOfMonth(_ date: Date) -> Date {
        let startOfMonth = getStartOfMonth(date)
        return isoCalendar.date(byAdding: DateComponents(month: 1, second: -1), to: startOfMonth)!
    }
    
    // MARK: - DueDate Formatting
    
    func formatDueDate(_ dueDate: DueDate) -> String {
        switch dueDate {
        case .none:
            return "No due date"
            
        case .exact(let date):
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter.string(from: date)
            
        case .scoped(let scope, let referenceDate):
            let refDate = referenceDate ?? Date()
            switch scope {
            case .day:
                if Calendar.current.isDateInToday(refDate) {
                    return "Today"
                } else if Calendar.current.isDateInTomorrow(refDate) {
                    return "Tomorrow"
                } else {
                    let formatter = DateFormatter()
                    formatter.dateStyle = .medium
                    return formatter.string(from: refDate)
                }
                
            case .week:
                let weekNumber = getISOWeekNumber(for: refDate)
                let year = getISOYear(for: refDate)
                let currentWeek = getISOWeekNumber(for: Date())
                let currentYear = getISOYear(for: Date())
                
                if weekNumber == currentWeek && year == currentYear {
                    return "This Week"
                } else if weekNumber == currentWeek + 1 && year == currentYear {
                    return "Next Week"
                } else {
                    return "Week \(weekNumber), \(year)"
                }
                
            case .month:
                let formatter = DateFormatter()
                formatter.dateFormat = "MMMM yyyy"
                return formatter.string(from: refDate)
            }
            
        case .recurring(let interval, _, let endDate, _):
            let intervalText = interval.rawValue.lowercased().capitalized
            if let endDate = endDate {
                let formatter = DateFormatter()
                formatter.dateStyle = .short
                return "\(intervalText) until \(formatter.string(from: endDate))"
            } else {
                return "\(intervalText)"
            }
        }
    }
    
    func shortFormatDueDate(_ dueDate: DueDate) -> String {
        switch dueDate {
        case .none:
            return "—"
        case .exact(let date):
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            return formatter.string(from: date)
        case .scoped(let scope, _):
            switch scope {
            case .day: return "Today"
            case .week: return "This Week"
            case .month: return "This Month"
            }
        case .recurring(let interval, _, _, _):
            return interval.rawValue.prefix(1).uppercased() + interval.rawValue.dropFirst().lowercased()
        }
    }
    
    // MARK: - Time Formatting
    
    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
