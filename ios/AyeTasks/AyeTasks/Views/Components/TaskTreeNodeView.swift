//
//  TaskTreeNodeView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct TaskTreeNodeView: View {
    let node: TaskTreeNode
    let isExpanded: Bool
    let isMoving: Bool
    let onToggleExpand: () -> Void
    let onTap: () -> Void
    let onDrop: (String) -> Void
    let onStatusChange: (TaskStatus) -> Void
    let onDelete: () -> Void
    
    @State private var isDropTarget = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Node content
            HStack(spacing: 8) {
                // Indentation
                ForEach(0..<node.depth, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 2)
                        .padding(.leading, 8)
                }
                
                // Expand/collapse button
                if !node.children.isEmpty {
                    Button(action: onToggleExpand) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 20, height: 20)
                    }
                } else {
                    Spacer()
                        .frame(width: 20)
                }
                
                // Color indicator
                if let colorHex = node.color {
                    Circle()
                        .fill(Color(hex: colorHex) ?? .gray)
                        .frame(width: 10, height: 10)
                }
                
                // Task content - siguiendo estructura de TaskCell
                VStack(alignment: .leading, spacing: 6) {
                    // Título arriba
                    Text(node.title)
                        .font(.body)
                        .fontWeight(node.depth == 0 ? .semibold : .regular)
                    
                    // Descripción en medio (si existe)
                    if let description = node.description, !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    
                    // Metadata abajo
                    HStack(spacing: 8) {
                        // Status
                        HStack(spacing: 3) {
                            Image(systemName: node.status.icon)
                                .font(.caption2)
                            Text(node.status.displayName)
                                .font(.caption2)
                        }
                        .foregroundColor(node.status.color)
                        
                        // Due date
                        if case .none = node.dueDate {
                            // Don't show
                        } else {
                            HStack(spacing: 3) {
                                Image(systemName: "calendar")
                                    .font(.caption2)
                                Text(DateUtils.shared.shortFormatDueDate(node.dueDate))
                                    .font(.caption2)
                            }
                            .foregroundColor(.secondary)
                        }
                        
                        // Tags (limited display)
                        if !node.tags.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "tag")
                                    .font(.caption2)
                                Text("\(node.tags.count)")
                                    .font(.caption2)
                            }
                            .foregroundColor(.orange)
                        }
                        
                        Spacer()
                        
                        // Child count badge
                        if !node.children.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "arrow.down.forward")
                                    .font(.caption2)
                                Text("\(node.children.count)")
                                    .font(.caption2)
                            }
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                        }
                    }
                }
                
                Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(
                isDropTarget ? Color.orange.opacity(0.1) : Color.clear
            )
            .opacity(isMoving ? 0.5 : 1.0)
            .contentShape(Rectangle())
            .onTapGesture {
                onTap()
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                if node.status != .done {
                    Button {
                        onStatusChange(.done)
                    } label: {
                        Label("Done", systemImage: "checkmark")
                    }
                    .tint(.green)
                }
            }
            .onDrag {
                return NSItemProvider(object: node.id as NSString)
            }
            .onDrop(of: [.text], isTargeted: $isDropTarget) { providers in
                providers.first?.loadObject(ofClass: NSString.self) { draggedId, _ in
                    if let draggedId = draggedId as? String, draggedId != node.id {
                        DispatchQueue.main.async {
                            onDrop(draggedId)
                        }
                    }
                }
                return true
            }
        }
    }
}

struct TaskTreeNodeView_Previews: PreviewProvider {
    static var previews: some View {
        TaskTreeNodeView(
            node: TaskTreeNode(
                id: "1",
                userId: "user1",
                parentId: nil,
                title: "University",
                description: nil,
                color: "#4A90E2",
                tags: ["education"],
                status: .inProgress,
                createdAt: Date(),
                startDate: nil,
                dueDate: .none,
                updatedAt: Date(),
                depth: 0,
                children: []
            ),
            isExpanded: true,
            isMoving: false,
            onToggleExpand: {},
            onTap: {},
            onDrop: { _ in },
            onStatusChange: { _ in },
            onDelete: {}
        )
    }
}
