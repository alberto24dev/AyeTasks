//
//  TaskCell.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI
import os.log

struct TaskCell: View {
    let task: AyeTask
    var onStatusChange: ((TaskStatus) -> Void)?
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?
    
    private let logger = Logger(subsystem: "com.ayetasks", category: "TaskCell")
    
    var body: some View {
        HStack(spacing: 12) {
            // Color indicator
            if let colorHex = task.color {
                Circle()
                    .fill(Color(hex: colorHex) ?? .gray)
                    .frame(width: 12, height: 12)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                // Title
                Text(task.title)
                    .font(.body)
                    .fontWeight(.medium)
                
                // Tags
                if !task.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(task.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange.opacity(0.1))
                                    .foregroundColor(.orange)
                                    .cornerRadius(4)
                            }
                        }
                    }
                }
                
                // Due date and status
                HStack(spacing: 8) {
                    // Status
                    Label(task.status.displayName, systemImage: task.status.icon)
                        .font(.caption)
                        .foregroundColor(task.status.color)
                    
                    // Due date
                    if case .none = task.dueDate {
                        // Don't show anything
                    } else {
                        Text("•")
                            .foregroundColor(.secondary)
                        
                        Text(DateUtils.shared.shortFormatDueDate(task.dueDate))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if let onDelete = onDelete {
                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
            }
            
            if let onEdit = onEdit {
                Button(action: onEdit) {
                    Label("Edit", systemImage: "pencil")
                }
                .tint(.orange)
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if task.status != .done, let onStatusChange = onStatusChange {
                Button {
                    onStatusChange(.done)
                } label: {
                    Label("Done", systemImage: "checkmark")
                }
                .tint(.green)
            }
        }
    }
}

struct TaskCell_Previews: PreviewProvider {
    static var previews: some View {
        List {
            TaskCell(
                task: AyeTask(
                    id: "1",
                    userId: "user1",
                    parentId: nil,
                    title: "Complete Backend API",
                    description: nil,
                    color: "#4A90E2",
                    tags: ["backend", "urgent"],
                    status: .inProgress,
                    createdAt: Date(),
                    startDate: nil,
                    dueDate: .scoped(scope: .week, referenceDate: Date()),
                    updatedAt: Date(),
                    depth: 0
                )
            )
        }
    }
}
