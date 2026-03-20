//
//  DueDatePicker.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

struct DueDatePicker: View {
    @Binding var dueDate: DueDate
    @State private var selectedType: DueDateType = .none
    
    // Exact
    @State private var exactDate = Date()
    
    // Scoped
    @State private var scopedScope: DueDate.DateScope = .week
    @State private var scopedReferenceDate = Date()
    
    // Recurring
    @State private var recurringInterval: DueDate.RecurrenceInterval = .weekly
    @State private var recurringStartDate = Date()
    @State private var recurringHasEndDate = false
    @State private var recurringEndDate = Date()
    
    enum DueDateType: String, CaseIterable {
        case none = "None"
        case exact = "Exact Date"
        case scoped = "Scoped"
        case recurring = "Recurring"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Type selector
            Picker("Due Date Type", selection: $selectedType) {
                ForEach(DueDateType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedType) {
                updateDueDateFromSelection()
            }
            
            // Type-specific options
            switch selectedType {
            case .none:
                Text("No due date set")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
            case .exact:
                DatePicker("Date and Time", selection: $exactDate)
                    .onChange(of: exactDate) {
                        updateDueDateFromSelection()
                    }
                
            case .scoped:
                VStack(alignment: .leading, spacing: 12) {
                    Picker("Scope", selection: $scopedScope) {
                        Text("Day").tag(DueDate.DateScope.day)
                        Text("Week").tag(DueDate.DateScope.week)
                        Text("Month").tag(DueDate.DateScope.month)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: scopedScope) {
                        updateDueDateFromSelection()
                    }
                    
                    DatePicker("Scoped Reference Date", selection: $scopedReferenceDate, displayedComponents: .date)
                        .onChange(of: scopedReferenceDate) {
                            updateDueDateFromSelection()
                        }
                    
                    // Preview
                    Text("Preview: \(DateUtils.shared.formatDueDate(.scoped(scope: scopedScope, referenceDate: scopedReferenceDate)))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
            case .recurring:
                VStack(alignment: .leading, spacing: 12) {
                    Picker("Recurrence Interval", selection: $recurringInterval) {
                        Text("Daily").tag(DueDate.RecurrenceInterval.daily)
                        Text("Weekly").tag(DueDate.RecurrenceInterval.weekly)
                        Text("Biweekly").tag(DueDate.RecurrenceInterval.biweekly)
                        Text("Monthly").tag(DueDate.RecurrenceInterval.monthly)
                        Text("Quarterly").tag(DueDate.RecurrenceInterval.quarterly)
                        Text("Yearly").tag(DueDate.RecurrenceInterval.yearly)
                    }
                    .onChange(of: recurringInterval) {
                        updateDueDateFromSelection()
                    }
                    
                    DatePicker("Recurring Start Date", selection: $recurringStartDate, displayedComponents: .date)
                        .onChange(of: recurringStartDate) {
                            updateDueDateFromSelection()
                        }
                    
                    Toggle("Set Recurring End Date", isOn: $recurringHasEndDate)
                        .onChange(of: recurringHasEndDate) {
                            updateDueDateFromSelection()
                        }
                    
                    if recurringHasEndDate {
                        DatePicker("Recurring End Date", selection: $recurringEndDate, displayedComponents: .date)
                            .onChange(of: recurringEndDate) {
                                updateDueDateFromSelection()
                            }
                    }
                    
                    // Preview
                    Text("Preview: \(DateUtils.shared.formatDueDate(dueDate))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .onAppear {
            initializeFromDueDate()
        }
    }
    
    private func initializeFromDueDate() {
        switch dueDate {
        case .none:
            selectedType = .none
            
        case .exact(let date):
            selectedType = .exact
            exactDate = date
            
        case .scoped(let scope, let referenceDate):
            selectedType = .scoped
            scopedScope = scope
            scopedReferenceDate = referenceDate ?? Date()
            
        case .recurring(let interval, let startDate, let endDate, _):
            selectedType = .recurring
            recurringInterval = interval
            recurringStartDate = startDate
            recurringHasEndDate = endDate != nil
            recurringEndDate = endDate ?? Date()
        }
    }
    
    private func updateDueDateFromSelection() {
        switch selectedType {
        case .none:
            dueDate = .none
            
        case .exact:
            dueDate = .exact(date: exactDate)
            
        case .scoped:
            dueDate = .scoped(scope: scopedScope, referenceDate: scopedReferenceDate)
            
        case .recurring:
            dueDate = .recurring(
                interval: recurringInterval,
                startDate: recurringStartDate,
                endDate: recurringHasEndDate ? recurringEndDate : nil,
                offsetConfig: nil
            )
        }
    }
}

struct DueDatePicker_Previews: PreviewProvider {
    static var previews: some View {
        Form {
            Section("Due Date") {
                DueDatePicker(dueDate: .constant(.none))
            }
        }
    }
}
