//
//  TaskStatus.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import SwiftUI

enum TaskStatus: String, Codable, CaseIterable {
    case pending = "PENDING"
    case inProgress = "IN_PROGRESS"
    case done = "DONE"
    case archived = "ARCHIVED"
    
    var displayName: String {
        switch self {
        case .pending: return "Pending"
        case .inProgress: return "In Progress"
        case .done: return "Done"
        case .archived: return "Archived"
        }
    }
    
    var icon: String {
        switch self {
        case .pending: return "circle"
        case .inProgress: return "circle.lefthalf.filled"
        case .done: return "checkmark.circle.fill"
        case .archived: return "archivebox.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .pending: return .gray
        case .inProgress: return .orange
        case .done: return .green
        case .archived: return .orange
        }
    }
}
