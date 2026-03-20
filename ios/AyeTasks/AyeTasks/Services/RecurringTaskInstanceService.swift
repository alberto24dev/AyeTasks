//
//  RecurringTaskInstanceService.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import Combine

// MARK: - Recurring Task Instance

struct RecurringTaskInstance: Codable {
    let taskId: String
    let date: Date
    let status: String
    
    var key: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        return "\(taskId)_\(dateFormatter.string(from: date))"
    }
}

// MARK: - Service

class RecurringTaskInstanceService: ObservableObject {
    static let shared = RecurringTaskInstanceService()
    
    @Published var lastUpdate = Date()
    
    private let userDefaults = UserDefaults.standard
    private let storageKey = "recurringTaskInstances"
    
    private init() {}
    
    // MARK: - Get Status
    
    func getStatus(for taskId: String, on date: Date) -> TaskStatus {
        let instances = loadInstances()
        let key = makeKey(taskId: taskId, date: date)
        
        if let instance = instances[key], let status = TaskStatus(rawValue: instance.status) {
            return status
        }
        
        // Return PENDING by default for new instances
        return .pending
    }
    
    // MARK: - Set Status
    
    func setStatus(_ status: TaskStatus, for taskId: String, on date: Date) {
        var instances = loadInstances()
        let instance = RecurringTaskInstance(
            taskId: taskId,
            date: Calendar.current.startOfDay(for: date),
            status: status.rawValue
        )
        instances[instance.key] = instance
        saveInstances(instances)
        
        // Notify observers of the change
        DispatchQueue.main.async {
            self.lastUpdate = Date()
        }
    }
    
    // MARK: - Clear Status
    
    func clearStatus(for taskId: String, on date: Date) {
        var instances = loadInstances()
        let key = makeKey(taskId: taskId, date: date)
        instances.removeValue(forKey: key)
        saveInstances(instances)
        
        // Notify observers of the change
        DispatchQueue.main.async {
            self.lastUpdate = Date()
        }
    }
    
    // MARK: - Clear All for Task
    
    func clearAllStatuses(for taskId: String) {
        var instances = loadInstances()
        instances = instances.filter { !$0.key.starts(with: "\(taskId)_") }
        saveInstances(instances)
        
        // Notify observers of the change
        DispatchQueue.main.async {
            self.lastUpdate = Date()
        }
    }
    
    // MARK: - Private Helpers
    
    private func makeKey(taskId: String, date: Date) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let calendar = Calendar.current
        let normalizedDate = calendar.startOfDay(for: date)
        return "\(taskId)_\(dateFormatter.string(from: normalizedDate))"
    }
    
    private func loadInstances() -> [String: RecurringTaskInstance] {
        guard let data = userDefaults.data(forKey: storageKey),
              let instances = try? JSONDecoder().decode([String: RecurringTaskInstance].self, from: data) else {
            return [:]
        }
        return instances
    }
    
    private func saveInstances(_ instances: [String: RecurringTaskInstance]) {
        if let data = try? JSONEncoder().encode(instances) {
            userDefaults.set(data, forKey: storageKey)
        }
    }
}
