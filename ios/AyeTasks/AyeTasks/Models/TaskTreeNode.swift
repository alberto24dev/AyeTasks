//
//  TaskTreeNode.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

struct TaskTreeNode: Codable, Identifiable {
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
    var children: [TaskTreeNode]
    
    // MARK: - Tree Navigation
    
    func findNode(id: String) -> TaskTreeNode? {
        if self.id == id {
            return self
        }
        
        for child in children {
            if let found = child.findNode(id: id) {
                return found
            }
        }
        
        return nil
    }
    
    mutating func removeChild(id: String) -> TaskTreeNode? {
        if let index = children.firstIndex(where: { $0.id == id }) {
            return children.remove(at: index)
        }
        
        for i in 0..<children.count {
            if let removed = children[i].removeChild(id: id) {
                return removed
            }
        }
        
        return nil
    }
    
    mutating func addChild(_ node: TaskTreeNode) {
        children.append(node)
    }
    
    // Convert to AyeTask
    func toTask() -> AyeTask {
        AyeTask(
            id: id,
            userId: userId,
            parentId: parentId,
            title: title,
            description: description,
            color: color,
            tags: tags,
            status: status,
            createdAt: createdAt,
            startDate: startDate,
            dueDate: dueDate,
            updatedAt: updatedAt,
            depth: depth
        )
    }
    
    // Get all tasks in flat list
    func flattenedTasks() -> [AyeTask] {
        var tasks: [AyeTask] = [toTask()]
        for child in children {
            tasks.append(contentsOf: child.flattenedTasks())
        }
        return tasks
    }
}
