//
//  AyeTasksApp.swift
//  AyeTasks
//
//  Created by Jose Alberto Montero Martinez on 1/29/26.
//

import SwiftUI

@main
struct AyeTasksApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isAuthenticated {
                    ContentView()
                } else {
                    LoginView()
                }
            }
            .environmentObject(authViewModel)
        }
    }
}
