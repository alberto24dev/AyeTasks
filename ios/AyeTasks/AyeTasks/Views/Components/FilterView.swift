//
//  FilterView.swift
//  AyeTasks
//

import SwiftUI

struct FilterView: View {
    @ObservedObject var viewModel: TaskListViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section("Status") {
                    Picker("Status Filter", selection: $viewModel.selectedStatus) {
                        Text("All").tag(nil as TaskStatus?)
                        ForEach(TaskStatus.allCases, id: \.self) { status in
                            Label(status.displayName, systemImage: status.icon)
                                .tag(status as TaskStatus?)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                
                if !viewModel.availableTags.isEmpty {
                    Section("Tags") {
                        ForEach(viewModel.availableTags, id: \.self) { tag in
                            Button {
                                viewModel.toggleTagFilter(tag)
                            } label: {
                                HStack {
                                    Text(tag)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    if viewModel.selectedTags.contains(tag) {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.orange)
                                    }
                                }
                            }
                        }
                    }
                }
                
                Section {
                    Button("Clear All Filters") {
                        viewModel.clearFilters()
                        dismiss()
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onChange(of: viewModel.selectedStatus) {
                Task { @MainActor in
                    await viewModel.loadTasks()
                }
            }
            .onChange(of: viewModel.selectedTags) {
                Task { @MainActor in
                    await viewModel.loadTasks()
                }
            }
        }
    }
}
