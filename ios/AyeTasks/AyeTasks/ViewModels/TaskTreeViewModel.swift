//
//  TaskTreeViewModel.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation
import Combine

@MainActor
class TaskTreeViewModel: ObservableObject {
    @Published var rootNodes: [TaskTreeNode] = []
    @Published var expandedNodeIds: Set<String> = []
    @Published var isLoading = false
    @Published var isDragging = false
    @Published var movingTaskId: String?
    
    private let taskRepository = TaskRepository()
    
    // MARK: - Load Tree
    
    func loadTree() async {
        isLoading = true
        
        do {
            let response = try await taskRepository.getTaskTree()
            rootNodes = response.tasks
            
        } catch {
            print("Error loading tree: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    // MARK: - Expand/Collapse
    
    func toggleExpanded(_ nodeId: String) {
        if expandedNodeIds.contains(nodeId) {
            expandedNodeIds.remove(nodeId)
        } else {
            expandedNodeIds.insert(nodeId)
        }
    }
    
    func isExpanded(_ nodeId: String) -> Bool {
        return expandedNodeIds.contains(nodeId)
    }
    
    // MARK: - Move Task (Drag & Drop)
    
    func canMoveTask(_ taskId: String, toParent newParentId: String?) async -> Bool {
        // Find the task being moved
        guard let taskNode = findNode(id: taskId, in: rootNodes) else {
            return false
        }
        
        // Can't move to itself
        if taskId == newParentId {
            return false
        }
        
        // Check for cycle: Can't move to own descendant
        if let newParentId = newParentId {
            if isDescendant(nodeId: newParentId, of: taskId, in: rootNodes) {
                return false
            }
        }
        
        // Check depth limit (25 levels max)
        let newParentDepth = newParentId == nil ? -1 : (findNode(id: newParentId!, in: rootNodes)?.depth ?? -1)
        let taskSubtreeDepth = calculateSubtreeDepth(taskNode)
        
        if newParentDepth + taskSubtreeDepth + 1 > 24 { // 0-indexed, so 24 is max
            return false
        }
        
        return true
    }
    
    func moveTask(_ taskId: String, toParent newParentId: String?) async {
        // Validate move
        let canMove = await canMoveTask(taskId, toParent: newParentId)
        guard canMove else {
            print("Cannot move task: would exceed depth limit or create a cycle")
            return
        }
        
        movingTaskId = taskId
        
        do {
            let request = UpdateTaskRequest(
                title: nil,
                description: nil,
                parentId: newParentId == nil ? "" : newParentId, // Empty string = move to root
                color: nil,
                tags: nil,
                status: nil,
                startDate: nil,
                dueDate: nil
            )
            
            let updatedTask = try await taskRepository.updateTask(id: taskId, request)
            
            // Update local tree
            updateLocalTree(taskId: taskId, updatedTask: updatedTask)
            
        } catch {
            print("Error moving task: \(error.localizedDescription)")
        }
        
        movingTaskId = nil
    }
    
    // MARK: - Local Tree Updates
    
    private func updateLocalTree(taskId: String, updatedTask: AyeTask) {
        // Remove node from old position
        guard var movedNode = removeNode(id: taskId, from: &rootNodes) else {
            return
        }
        
        // Update the moved node with new data
        movedNode.parentId = updatedTask.parentId
        movedNode.depth = updatedTask.depth
        
        // Update depths of all children recursively
        updateChildrenDepths(&movedNode, parentDepth: updatedTask.depth)
        
        // Insert at new position
        if let newParentId = updatedTask.parentId {
            // Find new parent and add as child
            if var parentNode = findNode(id: newParentId, in: rootNodes) {
                parentNode.children.append(movedNode)
                replaceNode(id: newParentId, with: parentNode, in: &rootNodes)
            }
        } else {
            // Add to root
            rootNodes.append(movedNode)
        }
    }
    
    private func updateChildrenDepths(_ node: inout TaskTreeNode, parentDepth: Int) {
        for i in 0..<node.children.count {
            node.children[i].depth = parentDepth + 1
            updateChildrenDepths(&node.children[i], parentDepth: parentDepth + 1)
        }
    }
    
    // MARK: - Tree Navigation Helpers
    
    private func findNode(id: String, in nodes: [TaskTreeNode]) -> TaskTreeNode? {
        for node in nodes {
            if node.id == id {
                return node
            }
            if let found = findNode(id: id, in: node.children) {
                return found
            }
        }
        return nil
    }
    
    private func removeNode(id: String, from nodes: inout [TaskTreeNode]) -> TaskTreeNode? {
        if let index = nodes.firstIndex(where: { $0.id == id }) {
            return nodes.remove(at: index)
        }
        
        for i in 0..<nodes.count {
            if let removed = removeNode(id: id, from: &nodes[i].children) {
                return removed
            }
        }
        
        return nil
    }
    
    private func replaceNode(id: String, with newNode: TaskTreeNode, in nodes: inout [TaskTreeNode]) {
        if let index = nodes.firstIndex(where: { $0.id == id }) {
            nodes[index] = newNode
            return
        }
        
        for i in 0..<nodes.count {
            replaceNode(id: id, with: newNode, in: &nodes[i].children)
        }
    }
    
    private func isDescendant(nodeId: String, of ancestorId: String, in nodes: [TaskTreeNode]) -> Bool {
        guard let ancestorNode = findNode(id: ancestorId, in: nodes) else {
            return false
        }
        return findNode(id: nodeId, in: ancestorNode.children) != nil
    }
    
    private func calculateSubtreeDepth(_ node: TaskTreeNode) -> Int {
        if node.children.isEmpty {
            return 0
        }
        return 1 + (node.children.map { calculateSubtreeDepth($0) }.max() ?? 0)
    }
    
    // MARK: - Delete Task
    
    func deleteTask(_ taskId: String) async {
        do {
            _ = try await taskRepository.deleteTask(id: taskId)
            
            // Remove from local tree (children are promoted by backend)
            // For simplicity, just reload the tree
            await loadTree()
            
        } catch {
            print("Error deleting task: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Update Task Status
    
    func updateTaskStatus(_ taskId: String, newStatus: TaskStatus) async {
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
            
            let updatedTask = try await taskRepository.updateTask(id: taskId, request)
            
            // Update local node
            updateLocalNodeStatus(taskId: taskId, newStatus: updatedTask.status)
            
        } catch {
            print("Error updating task status: \(error.localizedDescription)")
        }
    }
    
    private func updateLocalNodeStatus(taskId: String, newStatus: TaskStatus) {
        updateNodeInPlace(id: taskId, in: &rootNodes) { node in
            node.status = newStatus
        }
    }
    
    private func updateNodeInPlace(id: String, in nodes: inout [TaskTreeNode], update: (inout TaskTreeNode) -> Void) {
        for i in 0..<nodes.count {
            if nodes[i].id == id {
                update(&nodes[i])
                return
            }
            updateNodeInPlace(id: id, in: &nodes[i].children, update: update)
        }
    }
}
