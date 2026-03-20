//
//  TaskListViewModel.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import Combine

@MainActor
class TaskListViewModel: ObservableObject {
    @Published var tasks: [AyeTask] = []
    @Published var isLoading = false
    @Published var selectedStatus: TaskStatus?
    @Published var selectedTags: Set<String> = []
    @Published var dateFilter: DateRangeFilter?
    @Published var customDateRange: DateInterval?
    
    private let taskRepository = TaskRepository()
    
    // MARK: - Load Tasks
    
    func loadTasks() async {
        isLoading = true
        
        do {
            let statusFilter = selectedStatus?.rawValue
            let tagsFilter = selectedTags.isEmpty ? nil : Array(selectedTags)
            
            let response = try await taskRepository.getTasks(
                status: statusFilter,
                tags: tagsFilter
            )
            tasks = response.tasks
            
        } catch {
            print("Error loading tasks: \(error.localizedDescription)")
        }
        
        isLoading = false
    }

    // MARK: - Filtered Tasks (client-side date filtering)
    var filteredTasks: [AyeTask] {
        guard let dateRange = activeDateRange else { return tasks }
        return tasks.filter { isTask($0, in: dateRange) }
    }
    
    // MARK: - Update Task Status
    
    func updateTaskStatus(_ task: AyeTask, newStatus: TaskStatus, on date: Date? = nil) async {
        // Handle recurring instance if date is provided
        if let instanceDate = date, case .recurring = task.dueDate {
            RecurringTaskInstanceService.shared.setStatus(newStatus, for: task.id, on: instanceDate)
            return
        }
        
        // Handle regular task status update
        do {
            let request = UpdateTaskRequest(
                title: nil,
                description: nil,
                parentId: nil,
                color: nil,
                tags: nil,
                status: newStatus.rawValue,
                startDate: nil,
                dueDate: nil
            )
            
            let updatedTask = try await taskRepository.updateTask(id: task.id, request)
            
            // Update local task
            if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                tasks[index] = updatedTask
            }
            
        } catch {
            print("Error updating task status: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Delete Task
    
    func deleteTask(_ task: AyeTask) async {
        do {
            _ = try await taskRepository.deleteTask(id: task.id)
            
            // Remove from local list
            tasks.removeAll { $0.id == task.id }
            
        } catch {
            print("Error deleting task: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Filters
    func applyStatusFilter(_ status: TaskStatus?) {
        selectedStatus = status
        _Concurrency.Task { await loadTasks() }
    }
    
    func toggleTagFilter(_ tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
        _Concurrency.Task { await loadTasks() }
    }
    
    func clearFilters() {
        selectedStatus = nil
        selectedTags.removeAll()
        dateFilter = nil
        customDateRange = nil
        _Concurrency.Task { await loadTasks() }
    }

    // MARK: - Date Range Filters
    func setDateFilter(_ filter: DateRangeFilter?) {
        dateFilter = filter
    }
    
    func setCustomDateRange(start: Date, end: Date) {
        customDateRange = DateInterval(start: start, end: end)
        dateFilter = .custom
    }
    
    private var activeDateRange: ClosedRange<Date>? {
        guard let filter = dateFilter else { return nil }
        let utils = DateUtils.shared
        let today = Date()
        switch filter {
        case .today:
            let start = utils.getStartOfDay(today)
            let end = utils.getEndOfDay(today)
            return start...end
        case .tomorrow:
            let start = utils.getStartOfDay(Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today)
            let end = utils.getEndOfDay(start)
            return start...end
        case .thisWeek:
            let start = utils.getStartOfISOWeek(for: today)
            let end = utils.getEndOfISOWeek(for: today)
            return start...end
        case .nextWeek:
            let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: today) ?? today
            let start = utils.getStartOfISOWeek(for: nextWeek)
            let end = utils.getEndOfISOWeek(for: nextWeek)
            return start...end
        case .thisMonth:
            let start = utils.getStartOfMonth(today)
            let end = utils.getEndOfMonth(today)
            return start...end
        case .custom:
            guard let interval = customDateRange else { return nil }
            let start = utils.getStartOfDay(interval.start)
            let end = utils.getEndOfDay(interval.end)
            return start...end
        }
    }
    
    private func isTask(_ task: AyeTask, in range: ClosedRange<Date>) -> Bool {
        let utils = DateUtils.shared
        let startOfRange = range.lowerBound
        let endOfRange = range.upperBound
        
        // Treat archived as visible here; UI decides whether to include. Calendar handles hide separately.
        // Include if startDate is inside
        if let start = task.startDate {
            let startDay = utils.getStartOfDay(start)
            if range.contains(startDay) { return true }
        }
        
        switch task.dueDate {
        case .none:
            return false
        case .exact(let date):
            let day = utils.getStartOfDay(date)
            return range.contains(day)
        case .scoped(let scope, let reference):
            let ref = reference ?? Date()
            switch scope {
            case .day:
                let day = utils.getStartOfDay(ref)
                return range.contains(day)
            case .week:
                let start = utils.getStartOfISOWeek(for: ref)
                let end = utils.getEndOfISOWeek(for: ref)
                return end >= startOfRange && start <= endOfRange
            case .month:
                let start = utils.getStartOfMonth(ref)
                let end = utils.getEndOfMonth(ref)
                return end >= startOfRange && start <= endOfRange
            }
        case .recurring(_, let startDate, let endDate, _):
            let start = utils.getStartOfDay(startDate)
            let end = endDate.map { utils.getEndOfDay($0) }
            let overlapsEnd = end ?? .distantFuture
            return overlapsEnd >= startOfRange && start <= endOfRange
        }
    }
    

    // MARK: - Available Tags
    
    var availableTags: [String] {
        let allTags = tasks.flatMap { $0.tags }
        return Array(Set(allTags)).sorted()
    }
}

// MARK: - Date Range Filter Type

enum DateRangeFilter: Equatable {
    case today
    case tomorrow
    case thisWeek
    case nextWeek
    case thisMonth
    case custom
}

