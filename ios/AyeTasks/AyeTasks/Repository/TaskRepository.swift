//
//  TaskRepository.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import Foundation

class TaskRepository {
    private let networkService = NetworkService.shared
    
    func getTasks(status: String? = nil, tags: [String]? = nil) async throws -> TaskListResponse {
        var endpoint = "/v1/tasks"
        var queryItems: [String] = []
        
        if let status = status {
            queryItems.append("status=\(status)")
        }
        if let tags = tags, !tags.isEmpty {
            queryItems.append("tags=\(tags.joined(separator: ","))")
        }
        
        if !queryItems.isEmpty {
            endpoint += "?" + queryItems.joined(separator: "&")
        }
        
        return try await networkService.request(endpoint: endpoint)
    }
    
    func getTaskTree() async throws -> TaskTreeResponse {
        return try await networkService.request(endpoint: "/v1/tasks/tree")
    }
    
    func getTask(id: String) async throws -> AyeTask {
        return try await networkService.request(endpoint: "/v1/tasks/\(id)")
    }
    
    func createTask(_ request: CreateTaskRequest) async throws -> AyeTask {
        return try await networkService.request(
            endpoint: "/v1/tasks",
            method: .post,
            body: request
        )
    }
    
    func updateTask(id: String, _ request: UpdateTaskRequest) async throws -> AyeTask {
        return try await networkService.request(
            endpoint: "/v1/tasks/\(id)",
            method: .put,
            body: request
        )
    }
    
    func deleteTask(id: String) async throws -> DeleteTaskResponse {
        return try await networkService.request(
            endpoint: "/v1/tasks/\(id)",
            method: .delete
        )
    }
}

// MARK: - Request Models

struct CreateTaskRequest: Encodable {
    let title: String
    let description: String?
    let parentId: String?
    let color: String?
    let tags: [String]?
    let status: String?
    let startDate: Date?
    let dueDate: DueDate
}

struct UpdateTaskRequest: Encodable {
    let title: String?
    let description: String?
    let parentId: String?
    let color: String?
    let tags: [String]?
    let status: String?
    let startDate: Date?
    let dueDate: DueDate?
}

// MARK: - Response Models

struct TaskListResponse: Decodable {
    let tasks: [AyeTask]
    let totalCount: Int
    
    enum CodingKeys: String, CodingKey {
        case tasks
        case totalCount = "total_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tasks = try container.decode([AyeTask].self, forKey: .tasks)
        totalCount = try container.decodeIfPresent(Int.self, forKey: .totalCount) ?? tasks.count
    }
}

struct TaskTreeResponse: Decodable {
    let tasks: [TaskTreeNode]
    let totalCount: Int
    
    enum CodingKeys: String, CodingKey {
        case tasks
        case totalCount = "total_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tasks = try container.decode([TaskTreeNode].self, forKey: .tasks)
        totalCount = try container.decodeIfPresent(Int.self, forKey: .totalCount) ?? tasks.count
    }
}

struct DeleteTaskResponse: Decodable {
    let message: String
    let deletedTaskId: String
    let promotedChildrenCount: Int
    
    enum CodingKeys: String, CodingKey {
        case message
        case deletedTaskId = "deleted_task_id"
        case promotedChildrenCount = "promoted_children_count"
    }
}
