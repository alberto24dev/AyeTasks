//
//  ParentSelectorView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

struct ParentSelectorView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var selectedParentId: String?
    let currentTaskId: String?
    let currentTaskDepth: Int
    
    @State private var tasks: [AyeTask] = []
    @State private var searchText = ""
    @State private var isLoading = true
    
    private let taskRepository = TaskRepository()
    
    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading...")
                } else {
                    List {
                        // Root option
                        Button {
                            selectedParentId = nil
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "house")
                                    .foregroundColor(.orange)
                                Text("Root (No Parent)")
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedParentId == nil {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.orange)
                                }
                            }
                        }
                        
                        // Task list
                        ForEach(filteredTasks) { task in
                            let disabled = isTaskDisabled(task)
                            
                            Button {
                                if !disabled {
                                    selectedParentId = task.id
                                    dismiss()
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    // Color indicator
                                    if let colorHex = task.color {
                                        Circle()
                                            .fill(Color(hex: colorHex) ?? .gray)
                                            .frame(width: 8, height: 8)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(task.title)
                                            .foregroundColor(disabled ? .secondary : .primary)
                                        
                                        Text(getBreadcrumbPath(for: task))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    if selectedParentId == task.id {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.orange)
                                    }
                                    
                                    if disabled {
                                        Text("Too deep")
                                            .font(.caption2)
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.red.opacity(0.1))
                                            .cornerRadius(4)
                                    }
                                }
                            }
                            .disabled(disabled)
                            .opacity(disabled ? 0.5 : 1.0)
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search tasks")
                }
            }
            .navigationTitle("Select Parent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadTasks()
            }
        }
    }
    
    private var filteredTasks: [AyeTask] {
        let filtered = tasks.filter { task in
            // Don't show current task
            if let currentTaskId = currentTaskId, task.id == currentTaskId {
                return false
            }
            return true
        }
        
        if searchText.isEmpty {
            return filtered
        } else {
            return filtered.filter { task in
                task.title.localizedCaseInsensitiveContains(searchText) ||
                task.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
    }
    
    private func isTaskDisabled(_ task: AyeTask) -> Bool {
        // Calculate if selecting this parent would exceed depth limit
        let parentDepth = task.depth
        let taskSubtreeDepth = currentTaskId == nil ? 0 : 0 // For new tasks, depth is 0
        
        // Max depth is 24 (0-indexed, so 25 levels)
        return parentDepth + taskSubtreeDepth + 1 > 24
    }
    
    private func getBreadcrumbPath(for task: AyeTask) -> String {
        // Build breadcrumb from parent chain
        var path: [String] = []
        var current: AyeTask? = task
        
        while let currentTask = current, let parentId = currentTask.parentId {
            if let parent = tasks.first(where: { $0.id == parentId }) {
                path.insert(parent.title, at: 0)
                current = parent
            } else {
                break
            }
        }
        
        if path.isEmpty {
            return "Root"
        } else {
            return path.joined(separator: " > ")
        }
    }
    
    private func loadTasks() async {
        isLoading = true
        
        do {
            let response = try await taskRepository.getTasks()
            tasks = response.tasks.sorted { $0.title < $1.title }
        } catch {
            print("Error loading tasks: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
}

struct ParentSelectorView_Previews: PreviewProvider {
    static var previews: some View {
        ParentSelectorView(
            selectedParentId: .constant(nil),
            currentTaskId: nil,
            currentTaskDepth: 0
        )
    }
}
