//
//  Task.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

struct AyeTask: Codable, Identifiable, Equatable {
    let id: String
    let userId: String
    var parentId: String?
    var title: String
    var description: String?
    var color: String?
    var tags: [String]
    var status: TaskStatus
    let createdAt: Date
    var startDate: Date?
    var dueDate: DueDate
    let updatedAt: Date
    var depth: Int
    
    static func == (lhs: AyeTask, rhs: AyeTask) -> Bool {
        lhs.id == rhs.id
    }
}
