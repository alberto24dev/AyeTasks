//
//  ContentView.swift
//  AyeTasks
//
//  Created by Jose Alberto Montero Martinez on 1/29/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            TaskListView()
                .tabItem {
                    Label("List", systemImage: "list.bullet")
                }
                .tag(0)
            
            TaskTreeView()
                .tabItem {
                    Label("Tree", systemImage: "list.bullet.indent")
                }
                .tag(1)
            
            CalendarView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
                .tag(2)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(3)
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        NavigationView {
            Form {
                if let user = authViewModel.currentUser {
                    Section("Account Information") {
                        if let fullName = user.fullName, !fullName.isEmpty {
                            LabeledContent {
                                Text(fullName)
                                    .foregroundColor(.primary)
                            } label: {
                                Label("Name", systemImage: "person.fill")
                            }
                        }
                        
                        LabeledContent {
                            Text(user.email)
                                .foregroundColor(.primary)
                        } label: {
                            Label("Email", systemImage: "envelope.fill")
                        }
                        
                        LabeledContent {
                            Text(user.isActive ? "Active" : "Inactive")
                                .foregroundColor(user.isActive ? .green : .red)
                        } label: {
                            Label("Status", systemImage: user.isActive ? "checkmark.circle.fill" : "xmark.circle.fill")
                        }
                        
                        LabeledContent {
                            Text(user.createdAt, style: .date)
                                .foregroundColor(.secondary)
                        } label: {
                            Label("Member Since", systemImage: "calendar.badge.plus")
                        }
                        
                        LabeledContent {
                            Text(user.id)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } label: {
                            Label("User ID", systemImage: "number")
                        }
                    }
                }
                
                Section {
                    Button("Log Out") {
                        // FIX: Use _Concurrency.Task to avoid conflict with your Task model
                        _Concurrency.Task { @MainActor in
                            await authViewModel.logout()
                        }
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthViewModel())
}
