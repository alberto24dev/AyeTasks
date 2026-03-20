//
//  TaskEditView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

struct TaskEditView: View {
    @Environment(\.dismiss) var dismiss
    let task: AyeTask?
    let onSave: (AyeTask) -> Void
    
    @State private var title = ""
    @State private var description = ""
    @State private var parentId: String?
    @State private var selectedColor: Color = .orange
    @State private var tags: [String] = []
    @State private var tagInput = ""
    @State private var status: TaskStatus = .pending
    @State private var startDate: Date?
    @State private var hasStartDate = false
    @State private var dueDate: DueDate = .none
    
    @State private var showingParentSelector = false
    @State private var isLoading = false
    @State private var showValidationError = false
    @State private var validationMessage = ""
    
    private let taskRepository = TaskRepository()
    
    var isEditing: Bool {
        task != nil
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Basic Info
                Section("Basic Information") {
                    TextField("Title", text: $title)
                    
                    TextField("Description (Optional)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                // Hierarchy
                Section("Hierarchy") {
                    Button {
                        showingParentSelector = true
                    } label: {
                        HStack {
                            Text("Parent Task")
                            Spacer()
                            Text(parentId == nil ? "None" : "Selected")
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Status
                Section("Status") {
                    Picker("Status", selection: $status) {
                        ForEach(TaskStatus.allCases, id: \.self) { status in
                            Label(status.displayName, systemImage: status.icon)
                                .tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                // Dates
                Section("Dates") {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Task Start Date", isOn: $hasStartDate)
                        
                        if hasStartDate {
                            DatePicker("Start Date", selection: Binding(
                                get: { startDate ?? Date() },
                                set: { 
                                    startDate = Calendar.current.startOfDay(for: $0)
                                }
                            ), displayedComponents: .date)
                        }
                    }
                    
                    DueDatePicker(dueDate: $dueDate)
                }
                
                // Appearance
                Section("Appearance") {
                    ColorPicker("Task Color", selection: $selectedColor)
                }
                
                // Tags
                Section("Tags") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                HStack(spacing: 4) {
                                    Text(tag)
                                        .font(.subheadline)
                                    Button {
                                        tags.removeAll { $0 == tag }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.1))
                                .foregroundColor(.orange)
                                .cornerRadius(16)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    
                    HStack {
                        TextField("Add tag", text: $tagInput)
                            .onSubmit {
                                addTag()
                            }
                        
                        if !tagInput.isEmpty {
                            Button("Add") {
                                addTag()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Task" : "New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isLoading)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        saveTask()
                    } label: {
                        if isLoading {
                            ProgressView()
                        } else {
                            Text(isEditing ? "Save" : "Create")
                        }
                    }
                    .disabled(isLoading)
                }
            }
            .sheet(isPresented: $showingParentSelector) {
                ParentSelectorView(
                    selectedParentId: $parentId,
                    currentTaskId: task?.id,
                    currentTaskDepth: task?.depth ?? 0
                )
            }
            .alert("Validation Error", isPresented: $showValidationError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
            .onAppear {
                loadTaskData()
            }
        }
    }
    
    private func addTag() {
        let trimmed = tagInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !tags.contains(trimmed) {
            tags.append(trimmed)
            tagInput = ""
        }
    }
    
    private func loadTaskData() {
        guard let task = task else { return }
        
        title = task.title
        description = task.description ?? ""
        parentId = task.parentId
        if let colorHex = task.color {
            selectedColor = Color(hex: colorHex) ?? .orange
        }
        tags = task.tags
        status = task.status
        startDate = task.startDate
        hasStartDate = task.startDate != nil
        dueDate = task.dueDate
    }
    
    private func saveTask() {
        guard validate() else { return }
        
        isLoading = true
        
        Task {
            do {
                let colorHex = selectedColor.toHex()
                let savedTask: AyeTask
                
                if let existingTask = task {
                    let request = UpdateTaskRequest(
                        title: title,
                        description: description.isEmpty ? nil : description,
                        parentId: parentId,
                        color: colorHex,
                        tags: tags,
                        status: status.rawValue,
                        startDate: hasStartDate ? startDate : nil,
                        dueDate: dueDate
                    )
                    
                    savedTask = try await taskRepository.updateTask(id: existingTask.id, request)
                } else {
                    let request = CreateTaskRequest(
                        title: title,
                        description: description.isEmpty ? nil : description,
                        parentId: parentId,
                        color: colorHex,
                        tags: tags,
                        status: status.rawValue,
                        startDate: hasStartDate ? startDate : nil,
                        dueDate: dueDate
                    )
                    
                    savedTask = try await taskRepository.createTask(request)
                }
                
                await MainActor.run {
                    onSave(savedTask)
                    dismiss()
                }
                
            } catch {
                await MainActor.run {
                    print("Error saving task: \(error.localizedDescription)")
                    isLoading = false
                }
            }
        }
    }
    
    private func validate() -> Bool {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            validationMessage = "Please enter a title"
            showValidationError = true
            return false
        }
        
        return true
    }
}

struct TaskEditView_Previews: PreviewProvider {
    static var previews: some View {
        TaskEditView(task: nil, onSave: { _ in })
    }
}
