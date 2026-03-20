//
//  TaskListView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI
import os.log

struct TaskListView: View {
    @StateObject private var viewModel = TaskListViewModel()
    @State private var showingCreateTask = false
    @State private var selectedTask: AyeTask?
    @State private var showingDateRangePicker = false
    @State private var customRangeStart = Date()
    @State private var customRangeEnd = Date()
    @State private var selectedStatusOption: StatusSegmentOption = StatusSegmentOption(title: "All", status: nil)
    @State private var selectedDateFilter: DateFilterOption = DateFilterOption(filter: nil)
    
    private let logger = Logger(subsystem: "com.ayetasks", category: "TaskListView")
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filtros siempre arriba
                VStack(spacing: 10) {
                    statusPickerBar
                    dateFilterBar
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(Color(uiColor: .systemBackground))
                
                Divider()
                
                // Contenido que se expande
                ZStack {
                    if viewModel.isLoading {
                        ProgressView("Loading...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if viewModel.filteredTasks.isEmpty {
                        ContentUnavailableView {
                            Label("No Tasks", systemImage: "tray")
                        } description: {
                            Text(viewModel.selectedStatus != nil || !viewModel.selectedTags.isEmpty || viewModel.dateFilter != nil
                                ? "No tasks match your filters"
                                : "Create your first task to get started")
                        } actions: {
                            if viewModel.selectedStatus != nil || !viewModel.selectedTags.isEmpty || viewModel.dateFilter != nil {
                                Button("Clear Filters") {
                                    viewModel.clearFilters()
                                }
                            } else {
                                Button("Create Task") {
                                    showingCreateTask = true
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(viewModel.filteredTasks) { task in
                                    TaskCell(
                                        task: task,
                                        onStatusChange: { newStatus in
                                            Task {
                                                await viewModel.updateTaskStatus(task, newStatus: newStatus)
                                            }
                                        },
                                        onEdit: {
                                            selectedTask = task
                                        },
                                        onDelete: {
                                            Task {
                                                await viewModel.deleteTask(task)
                                            }
                                        }
                                    )
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            Task {
                                                await viewModel.deleteTask(task)
                                            }
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                    .padding(.horizontal)
                                    .onTapGesture {
                                        logger.info("Task tapped: \(task.id)")
                                        selectedTask = task
                                    }
                                    
                                    Divider()
                                        .padding(.leading, 16)
                                }
                            }
                            .padding(.bottom, 80) // Espacio para el botón
                        }
                        .refreshable {
                            await viewModel.loadTasks()
                        }
                    }
                }
                
                // Botón siempre abajo
                Divider()
                
                Button {
                    showingCreateTask = true
                } label: {
                    Label("Create Task", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(uiColor: .systemBackground))
            }
            .navigationTitle("Tasks")
            .sheet(item: $selectedTask) { task in
                logger.info("Presenting TaskDetailView for task: \(task.id), title: \(task.title)")
                return TaskDetailView(
                    task: task,
                    onUpdate: { updatedTask in
                        self.logger.info("Task updated: \(updatedTask.id)")
                        if let index = viewModel.tasks.firstIndex(where: { $0.id == updatedTask.id }) {
                            viewModel.tasks[index] = updatedTask
                        }
                    },
                    onDelete: {
                        self.logger.info("Task deleted: \(task.id)")
                        _Concurrency.Task {
                            await viewModel.deleteTask(task)
                        }
                    }
                )
            }
            .sheet(isPresented: $showingCreateTask) {
                TaskEditView(task: nil) { newTask in
                    _Concurrency.Task {
                        await viewModel.loadTasks()
                    }
                }
            }
            .sheet(isPresented: $showingDateRangePicker) {
                NavigationView {
                    Form {
                        Section("Custom Range") {
                            DatePicker("Start", selection: $customRangeStart, displayedComponents: .date)
                            DatePicker("End", selection: $customRangeEnd, in: customRangeStart..., displayedComponents: .date)
                        }
                    }
                    .navigationTitle("Choose Range")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("Cancel") { showingDateRangePicker = false }
                        }
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Apply") {
                                viewModel.setCustomDateRange(start: customRangeStart, end: customRangeEnd)
                                showingDateRangePicker = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .task {
                await viewModel.loadTasks()
            }
            .onAppear {
                syncStatusSelection(with: viewModel.selectedStatus)
                syncDateSelection(with: viewModel.dateFilter)
            }
            .onChange(of: selectedStatusOption) { _, newValue in
                viewModel.applyStatusFilter(newValue.status)
            }
            .onChange(of: viewModel.selectedStatus) { _, newStatus in
                syncStatusSelection(with: newStatus)
            }
            .onChange(of: selectedDateFilter) { _, newValue in
                if newValue.filter == nil {
                    viewModel.setDateFilter(nil)
                } else {
                    viewModel.setDateFilter(newValue.filter)
                }
            }
            .onChange(of: viewModel.dateFilter) { _, newFilter in
                syncDateSelection(with: newFilter)
            }
        }
    }

    // MARK: - Filter Bar
    private var dateFilterBar: some View {
        Picker("Date Range", selection: $selectedDateFilter) {
            ForEach(dateFilterOptions, id: \.self) { option in
                Text(option.title).tag(option)
            }
        }
        .pickerStyle(.segmented)
    }
    
    private var statusPickerBar: some View {
        Picker("Status", selection: $selectedStatusOption) {
            ForEach(statusOptions, id: \.self) { option in
                Text(option.title).tag(option)
            }
        }
        .pickerStyle(.segmented)
    }
    
    private var statusOptions: [StatusSegmentOption] {
        [
            StatusSegmentOption(title: "All", status: nil),
            StatusSegmentOption(title: "Pending", status: .pending),
            StatusSegmentOption(title: "In Progress", status: .inProgress),
            StatusSegmentOption(title: "Done", status: .done),
            StatusSegmentOption(title: "Archived", status: .archived)
        ]
    }
    
    private var dateFilterOptions: [DateFilterOption] {
        [
            DateFilterOption(filter: nil),
            DateFilterOption(filter: .today),
            DateFilterOption(filter: .tomorrow),
            DateFilterOption(filter: .thisWeek),
            DateFilterOption(filter: .thisMonth)
        ]
    }
    
    private func syncStatusSelection(with status: TaskStatus?) {
        if let match = statusOptions.first(where: { $0.status == status }) {
            selectedStatusOption = match
        } else if let all = statusOptions.first(where: { $0.status == nil }) {
            selectedStatusOption = all
        }
    }
    
    private func syncDateSelection(with filter: DateRangeFilter?) {
        if let match = dateFilterOptions.first(where: { $0.filter == filter }) {
            selectedDateFilter = match
        } else if let all = dateFilterOptions.first(where: { $0.filter == nil }) {
            selectedDateFilter = all
        }
    }
}

private struct StatusSegmentOption: Hashable, CustomStringConvertible {
    let title: String
    let status: TaskStatus?
    var description: String { title }
}

private struct DateFilterOption: Hashable, CustomStringConvertible {
    let filter: DateRangeFilter?
    
    var title: String {
        switch filter {
        case .none: return "All"
        case .today: return "Today"
        case .tomorrow: return "Tomorrow"
        case .thisWeek: return "Week"
        case .thisMonth: return "Month"
        case .nextWeek: return "Next"
        case .custom: return "Custom"
        }
    }
    
    var description: String { title }
}

struct TaskListView_Previews: PreviewProvider {
    static var previews: some View {
        TaskListView()
    }
}
