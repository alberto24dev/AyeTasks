//
//  TaskTreeView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

struct TaskTreeView: View {
    @StateObject private var viewModel = TaskTreeViewModel()
    @State private var selectedTask: AyeTask?
    @State private var showingCreateTask = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Contenido principal
                ZStack {
                    if viewModel.isLoading {
                        ProgressView("Loading...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if viewModel.rootNodes.isEmpty {
                        ContentUnavailableView {
                            Label("No Tasks", systemImage: "tree")
                        } description: {
                            Text("Create your first task to build your hierarchy")
                        } actions: {
                            Button("Create Task") {
                                showingCreateTask = true
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(viewModel.rootNodes) { node in
                                    renderNode(node)
                                }
                            }
                            .padding(.bottom, 80) // Espacio para el botón
                        }
                        .refreshable {
                            await viewModel.loadTree()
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
            .navigationTitle("Task Tree")
            .sheet(item: $selectedTask) { task in
                TaskDetailView(
                    task: task,
                    onUpdate: { updatedTask in
                        _Concurrency.Task {
                            await viewModel.loadTree()
                        }
                    },
                    onDelete: {
                        _Concurrency.Task {
                            await viewModel.deleteTask(task.id)
                        }
                    }
                )
            }
            .sheet(isPresented: $showingCreateTask) {
                TaskEditView(task: nil) { newTask in
                    _Concurrency.Task {
                        await viewModel.loadTree()
                    }
                }
            }
            .task {
                await viewModel.loadTree()
            }
        }
    }
    
    private func renderNode(_ node: TaskTreeNode) -> AnyView {
        AnyView(
            VStack(spacing: 0) {
                TaskTreeNodeView(
                    node: node,
                    isExpanded: viewModel.isExpanded(node.id),
                    isMoving: viewModel.movingTaskId == node.id,
                    onToggleExpand: {
                        viewModel.toggleExpanded(node.id)
                    },
                    onTap: {
                        selectedTask = node.toTask()
                    },
                    onDrop: { draggedTaskId in
                        _Concurrency.Task {
                            await viewModel.moveTask(draggedTaskId, toParent: node.id)
                        }
                    },
                    onStatusChange: { newStatus in
                        _Concurrency.Task {
                            await viewModel.updateTaskStatus(node.id, newStatus: newStatus)
                        }
                    },
                    onDelete: {
                        _Concurrency.Task {
                            await viewModel.deleteTask(node.id)
                        }
                    }
                )
                
                Divider()
                    .padding(.leading, CGFloat(node.depth * 20 + 16))
                
                // Render children if expanded
                if viewModel.isExpanded(node.id) {
                    ForEach(node.children) { child in
                        renderNode(child)
                    }
                }
            }
        )
    }
}

struct TaskTreeView_Previews: PreviewProvider {
    static var previews: some View {
        TaskTreeView()
    }
}
