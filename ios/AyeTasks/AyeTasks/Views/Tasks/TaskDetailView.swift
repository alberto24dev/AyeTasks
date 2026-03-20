//  TaskDetailView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI
import os.log

struct TaskDetailView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject private var recurringService = RecurringTaskInstanceService.shared
    
    let task: AyeTask
    let instanceDate: Date? // For recurring tasks
    let onUpdate: (AyeTask) -> Void
    let onDelete: () -> Void
    
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @State private var localStatus: TaskStatus
    @State private var isSaving = false
    
    private let logger = Logger(subsystem: "com.ayetasks", category: "TaskDetailView")
    
    init(task: AyeTask, instanceDate: Date? = nil, onUpdate: @escaping (AyeTask) -> Void, onDelete: @escaping () -> Void) {
        self.task = task
        self.instanceDate = instanceDate
        self.onUpdate = onUpdate
        self.onDelete = onDelete
        
        // Initialize local status
        if let date = instanceDate, case .recurring = task.dueDate {
            _localStatus = State(initialValue: RecurringTaskInstanceService.shared.getStatus(for: task.id, on: date))
        } else {
            _localStatus = State(initialValue: task.status)
        }
    }
    
    private var isRecurring: Bool {
        if case .recurring = task.dueDate { return true }
        return false
    }
    
    private var hasChanges: Bool {
        if isRecurring, let date = instanceDate {
            return RecurringTaskInstanceService.shared.getStatus(for: task.id, on: date) != localStatus
        } else {
            return task.status != localStatus
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                if let colorHex = task.color {
                                    Circle()
                                        .fill(Color(hex: colorHex) ?? .gray)
                                        .frame(width: 16, height: 16)
                                }
                                
                                Text(task.title)
                                    .font(.title)
                                    .fontWeight(.bold)
                            }
                            
                            // Status Selector
                            Picker("Status", selection: $localStatus) {
                                ForEach(TaskStatus.allCases, id: \.self) { status in
                                    Label(status.displayName, systemImage: status.icon)
                                        .tag(status)
                                }
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: localStatus) { oldValue, newValue in
                                handleStatusChange(newValue)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top)
                        
                        Divider()
                        
                        // Description
                        if let description = task.description, !description.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Description", systemImage: "text.alignleft")
                                    .font(.headline)
                                
                                Text(description)
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal)
                            .onAppear { logger.info("Rendering description section") }
                        }
                        
                        // Tags
                        if !task.tags.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Tags", systemImage: "tag")
                                    .font(.headline)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(task.tags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.subheadline)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(Color.orange.opacity(0.1))
                                                .foregroundColor(.orange)
                                                .cornerRadius(16)
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .onAppear { logger.info("Rendering tags section") }
                        }
                        
                        // Dates
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Dates", systemImage: "calendar")
                                .font(.headline)
                            
                            if let startDate = task.startDate {
                                HStack {
                                    Text("Start Date:")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text(startDate, style: .date)
                                }
                            }
                            
                            HStack {
                                Text("Due Date:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(DateUtils.shared.formatDueDate(task.dueDate))
                            }
                            
                            HStack {
                                Text("Created:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(task.createdAt, style: .date)
                            }
                            
                            HStack {
                                Text("Updated:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(task.updatedAt, style: .relative)
                            }
                        }
                        .font(.subheadline)
                        .padding(.horizontal)
                        .onAppear { logger.info("Rendering dates section") }
                        
                        // Hierarchy Info
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Hierarchy", systemImage: "tree")
                                .font(.headline)
                            
                            HStack {
                                Text("Depth:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("Level \(task.depth + 1)")
                            }
                            
                            if task.parentId != nil {
                                HStack {
                                    Text("Has Parent:")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            } else {
                                HStack {
                                    Text("Root Task")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Image(systemName: "house.fill")
                                        .foregroundColor(.orange)
                                }
                            }
                        }
                        .font(.subheadline)
                        .padding(.horizontal)
                        
                        Spacer()
                    }
                    .safeAreaInset(edge: .bottom) {
                        Color.clear.frame(height: 70)
                    }
                }
                
                // Floating Save Button (liquid glass style)
                VStack {
                    Spacer()
                    Button(action: saveChanges) {
                        HStack(spacing: 8) {
                            if isSaving {
                                ProgressView()
                            } else {
                                Image(systemName: "checkmark.circle")
                                Text("Save Changes")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .opacity(isSaving || !hasChanges ? 0.65 : 1)
                    .disabled(isSaving || !hasChanges)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button { showingEditSheet = true } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Divider()
                        Button(role: .destructive) { showingDeleteAlert = true } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                TaskEditView(task: task) { updatedTask in
                    onUpdate(updatedTask)
                }
            }
            .alert("Delete Task", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    onDelete()
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to delete this task? Its children will be promoted to the parent level.")
            }
        }
        .onAppear {
            logger.info("TaskDetailView appearing for task: \(task.id)")
        }
    }
    
    // MARK: - Helper Methods
    
    private func handleStatusChange(_ newStatus: TaskStatus) {
        logger.info("Status changed to: \(newStatus.rawValue)")
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            // we update local status immediately for UI responsiveness
            updateStatus(to: newStatus)
        }
    }
    
    private func saveChanges() {
        isSaving = true
        updateStatus(to: localStatus)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isSaving = false
        }
    }
    
    private func updateStatus(to newStatus: TaskStatus) {
        localStatus = newStatus
        if isRecurring, let date = instanceDate {
            RecurringTaskInstanceService.shared.setStatus(newStatus, for: task.id, on: date)
        } else {
            _Concurrency.Task {
                let taskRepository = TaskRepository()
                do {
                    // Se pasan todos los argumentos requeridos como nil, excepto el status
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
                    let updatedTask = try await taskRepository.updateTask(id: self.task.id, request)
                    await MainActor.run {
                        self.onUpdate(updatedTask)
                    }
                } catch {
                    await MainActor.run {
                        print("Error updating task status: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
}
