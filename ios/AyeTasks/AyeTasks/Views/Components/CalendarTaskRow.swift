//
//  CalendarTaskRow.swift
//  AyeTasks
//

import SwiftUI

struct CalendarTaskRow: View {
    @ObservedObject private var recurringService = RecurringTaskInstanceService.shared
    
    let task: AyeTask
    let dateType: TaskDateType
    let date: Date
    let onStatusChange: (TaskStatus) -> Void
    
    private var isRecurring: Bool {
        if case .recurring = task.dueDate {
            return true
        }
        return false
    }
    
    private var currentStatus: TaskStatus {
        if isRecurring {
            _ = recurringService.lastUpdate
            return RecurringTaskInstanceService.shared.getStatus(for: task.id, on: date)
        } else {
            return task.status
        }
    }
    
    private var recurringIntervalText: String? {
        if case .recurring(let interval, _, _, _) = task.dueDate {
            switch interval {
            case .daily: return "Daily"
            case .weekly: return "Weekly"
            case .biweekly: return "Biweekly"
            case .monthly: return "Monthly"
            case .quarterly: return "Quarterly"
            case .yearly: return "Yearly"
            }
        }
        return nil
    }
    
    private var dateTypePrefix: String {
        switch dateType {
        case .startDate:
            return "📍 Start"
        case .dueDate:
            return "🎯 Due"
        }
    }
    
    private var dateTypeColor: Color {
        switch dateType {
        case .startDate:
            return .green
        case .dueDate:
            return .orange
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Status Circle (tappable to change status)
            Menu {
                ForEach(TaskStatus.allCases, id: \.self) { status in
                    Button {
                        onStatusChange(status)
                    } label: {
                        Label(status.displayName, systemImage: status.icon)
                    }
                }
            } label: {
                Circle()
                    .fill(currentStatus.color)
                    .frame(width: 10, height: 10)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(task.title)
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if isRecurring {
                        Image(systemName: "repeat")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                
                HStack(spacing: 8) {
                    Text(dateTypePrefix)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(dateTypeColor.opacity(0.1))
                        .foregroundColor(dateTypeColor)
                        .cornerRadius(4)
                    
                    if let intervalText = recurringIntervalText {
                        Text(intervalText)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.1))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                    
                    Text(currentStatus.displayName)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(currentStatus.color.opacity(0.1))
                        .foregroundColor(currentStatus.color)
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            if let colorHex = task.color {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: colorHex) ?? .gray)
                    .frame(width: 4)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}
