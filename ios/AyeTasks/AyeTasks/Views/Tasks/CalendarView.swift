//
//  CalendarView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

// MARK: - Task Date Type

enum TaskDateType {
    case startDate
    case dueDate
}

struct TaskWithDateType: Identifiable {
    let id = UUID()
    let task: AyeTask
    let dateType: TaskDateType
    let date: Date // Add the specific date for this instance
}

struct TaskWithDate: Identifiable {
    let id: String
    let task: AyeTask
    let date: Date
}

struct CalendarView: View {
    @StateObject private var viewModel = TaskListViewModel()
    @ObservedObject private var recurringService = RecurringTaskInstanceService.shared
    @State private var selectedDate = Date()
    @State private var selectedMonth = Date()
    @State private var showingTaskDetail: TaskWithDate?
    @State private var showingTaskEdit = false
    
    private let calendar = Calendar.current
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Month Selector
                HStack {
                    Button {
                        changeMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                    }
                    
                    Spacer()
                    
                    Text(monthYearString)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Spacer()
                    
                    Button {
                        changeMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.title2)
                    }
                }
                .padding()
                
                // Calendar Grid
                VStack(spacing: 0) {
                    // Weekday Headers
                    HStack(spacing: 0) {
                        ForEach(weekdaySymbols, id: \.self) { symbol in
                            Text(symbol)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 8)
                    
                    // Calendar Days
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                        ForEach(daysInMonth, id: \.self) { date in
                            if let date = date {
                                CalendarDayCell(
                                    date: date,
                                    isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                                    isToday: calendar.isDateInToday(date),
                                    tasks: tasksWithTypesForDate(date).map { $0.task }
                                )
                                .onTapGesture {
                                    selectedDate = date
                                }
                            } else {
                                Color.clear
                                    .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }
                .padding(.horizontal)
                
                Divider()
                    .padding(.vertical)
                
                // Tasks for Selected Date
                VStack(alignment: .leading, spacing: 8) {
                    Text(selectedDateString)
                        .font(.headline)
                        .padding(.horizontal)
                    
                    if tasksWithTypesForDate(selectedDate).isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.checkmark")
                                .font(.system(size: 50))
                                .foregroundColor(.secondary)
                            
                            Text("No tasks for this date")
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(tasksWithTypesForDate(selectedDate)) { taskWithType in
                                    CalendarTaskRow(
                                        task: taskWithType.task,
                                        dateType: taskWithType.dateType,
                                        date: taskWithType.date,
                                        onStatusChange: { newStatus in
                                            updateTaskInstanceStatus(taskWithType.task, date: taskWithType.date, newStatus: newStatus)
                                        }
                                    )
                                    .onTapGesture {
                                        showingTaskDetail = TaskWithDate(
                                            id: taskWithType.task.id,
                                            task: taskWithType.task,
                                            date: taskWithType.date
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        selectedDate = Date()
                        selectedMonth = Date()
                    } label: {
                        Text("Today")
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingTaskEdit = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(item: $showingTaskDetail) { taskWithDate in
                TaskDetailView(
                    task: taskWithDate.task,
                    instanceDate: taskWithDate.date,
                    onUpdate: { updatedTask in
                        if let index = viewModel.tasks.firstIndex(where: { $0.id == taskWithDate.task.id }) {
                            viewModel.tasks[index] = updatedTask
                        }
                    },
                    onDelete: {
                        _Concurrency.Task {
                            await viewModel.deleteTask(taskWithDate.task)
                        }
                    }
                )
            }
            .sheet(isPresented: $showingTaskEdit) {
                TaskEditView(task: nil) { newTask in
                    viewModel.tasks.append(newTask)
                }
            }
            .task {
                await viewModel.loadTasks()
            }
        }
    }
    
    // MARK: - Helpers
    
    private func updateTaskInstanceStatus(_ task: AyeTask, date: Date, newStatus: TaskStatus) {
        // For recurring tasks, save instance-specific status
        if case .recurring = task.dueDate {
            RecurringTaskInstanceService.shared.setStatus(newStatus, for: task.id, on: date)
        } else {
            // For non-recurring tasks, update the task itself
            _Concurrency.Task {
                await viewModel.updateTaskStatus(task, newStatus: newStatus)
            }
        }
    }
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedMonth)
    }
    
    private var selectedDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d, yyyy"
        return formatter.string(from: selectedDate)
    }
    
    private var weekdaySymbols: [String] {
        let formatter = DateFormatter()
        return formatter.veryShortWeekdaySymbols
    }
    
    private var daysInMonth: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: selectedMonth) else {
            return []
        }
        
        let daysInMonth = calendar.range(of: .day, in: .month, for: selectedMonth)?.count ?? 0
        var days: [Date?] = []
        
        // Add empty cells for days before the first of the month
        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        for _ in 0..<(firstWeekday - 1) {
            days.append(nil)
        }
        
        // Add all days in the month
        for day in 0..<daysInMonth {
            if let date = calendar.date(byAdding: .day, value: day, to: monthInterval.start) {
                days.append(date)
            }
        }
        
        return days
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = newMonth
        }
    }
    
    private func tasksWithTypesForDate(_ date: Date) -> [TaskWithDateType] {
        var result: [TaskWithDateType] = []
        
        for task in viewModel.tasks {
            // Hide archived tasks from calendar
            if task.status == .archived { continue }
            // Check if task has recurring due date
            if case .recurring(let interval, let recurringStart, let endDate, _) = task.dueDate {
                let recurringBaseDate = calendar.startOfDay(for: recurringStart)
                
                // Check for due date
                if date >= recurringBaseDate {
                    let isInRange = if let endDate = endDate {
                        date <= calendar.startOfDay(for: endDate)
                    } else {
                        true
                    }
                    
                    if isInRange && isDateInRecurrence(date: date, startDate: recurringBaseDate, interval: interval) {
                        result.append(TaskWithDateType(task: task, dateType: .dueDate, date: date))
                    }
                }
                
                // Check for start date if exists and is different
                if let startDate = task.startDate {
                    let startBaseDate = calendar.startOfDay(for: startDate)
                    
                    // Only add start date if it's different from due date
                    if !calendar.isDate(startBaseDate, inSameDayAs: recurringBaseDate) {
                        if date >= startBaseDate {
                            let isInRange = if let endDate = endDate {
                                date <= calendar.startOfDay(for: endDate)
                            } else {
                                true
                            }
                            
                            if isInRange && isDateInRecurrence(date: date, startDate: startBaseDate, interval: interval) {
                                result.append(TaskWithDateType(task: task, dateType: .startDate, date: date))
                            }
                        }
                    }
                }
            } else {
                // For non-recurring tasks
                
                // Check start date
                if let startDate = task.startDate,
                   calendar.isDate(startDate, inSameDayAs: date) {
                    result.append(TaskWithDateType(task: task, dateType: .startDate, date: date))
                }
                
                // Check other due date types
                switch task.dueDate {
                case .exact(let dueDate):
                    if calendar.isDate(dueDate, inSameDayAs: date) {
                        result.append(TaskWithDateType(task: task, dateType: .dueDate, date: date))
                    }
                    
                case .scoped(_, let referenceDate):
                    if let refDate = referenceDate,
                       calendar.isDate(refDate, inSameDayAs: date) {
                        result.append(TaskWithDateType(task: task, dateType: .dueDate, date: date))
                    }
                    
                default:
                    break
                }
            }
        }
        
        return result
    }
    
    private func tasksForDate(_ date: Date) -> [AyeTask] {
        tasksWithTypesForDate(date).map { $0.task }
    }
    
    private func isDateInRecurrence(date: Date, startDate: Date, interval: DueDate.RecurrenceInterval) -> Bool {
        let dateStart = calendar.startOfDay(for: date)
        let recurringStart = calendar.startOfDay(for: startDate)
        
        // If it's the start date, always show it
        if calendar.isDate(dateStart, inSameDayAs: recurringStart) {
            return true
        }
        
        let components = calendar.dateComponents([.day, .weekOfYear, .month, .year], from: recurringStart, to: dateStart)
        
        switch interval {
        case .daily:
            return true // Every day after start date
            
        case .weekly:
            // Check if it's the same day of week and at least 1 week apart
            let startWeekday = calendar.component(.weekday, from: recurringStart)
            let dateWeekday = calendar.component(.weekday, from: dateStart)
            return startWeekday == dateWeekday && (components.weekOfYear ?? 0) >= 0
            
        case .biweekly:
            // Check if it's the same day of week and exactly 2 weeks apart (or multiples of 2)
            let startWeekday = calendar.component(.weekday, from: recurringStart)
            let dateWeekday = calendar.component(.weekday, from: dateStart)
            let weeksDiff = components.weekOfYear ?? 0
            return startWeekday == dateWeekday && weeksDiff >= 0 && weeksDiff % 2 == 0
            
        case .monthly:
            // Same day of month
            let startDay = calendar.component(.day, from: recurringStart)
            let dateDay = calendar.component(.day, from: dateStart)
            return startDay == dateDay && (components.month ?? 0) >= 0
            
        case .quarterly:
            // Every 3 months on the same day
            let startDay = calendar.component(.day, from: recurringStart)
            let dateDay = calendar.component(.day, from: dateStart)
            let monthsDiff = (components.year ?? 0) * 12 + (components.month ?? 0)
            return startDay == dateDay && monthsDiff >= 0 && monthsDiff % 3 == 0
            
        case .yearly:
            // Same month and day each year
            let startMonth = calendar.component(.month, from: recurringStart)
            let startDay = calendar.component(.day, from: recurringStart)
            let dateMonth = calendar.component(.month, from: dateStart)
            let dateDay = calendar.component(.day, from: dateStart)
            return startMonth == dateMonth && startDay == dateDay && (components.year ?? 0) >= 0
        }
    }
}

struct CalendarView_Previews: PreviewProvider {
    static var previews: some View {
        CalendarView()
            .environmentObject(AuthViewModel())
    }
}
