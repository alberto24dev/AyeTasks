//
//  LoginView.swift
//  AyeTasks
//
//  Created on 2/1/26.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.colorScheme) var colorScheme
    
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var fullName = ""
    
    // Colores adaptativos
    private var backgroundColor: Color {
        colorScheme == .dark ? .black : Color(red: 0.95, green: 0.95, blue: 0.97)
    }
    
    private var fieldBackgroundColor: Color {
        colorScheme == .dark ? Color(white: 0.1) : Color.white
    }
    
    private var textColor: Color {
        colorScheme == .dark ? .white : .black
    }
    
    private var secondaryTextColor: Color {
        colorScheme == .dark ? .gray : Color(red: 0.4, green: 0.4, blue: 0.4)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text("AyeTasks")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(textColor)
                        Text("Divide and Conquer")
                            .font(.system(size: 14))
                            .foregroundColor(secondaryTextColor)
                        Picker("Mode", selection: $isSignUp.animation()) {
                            Text("Log In").tag(false)
                            Text("Sign Up").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(8)
                        .padding(.horizontal, 40)
                        .padding(.top, 4)
                        .onAppear {
                            UISegmentedControl.appearance().selectedSegmentTintColor = UIColor.orange
                            UISegmentedControl.appearance().setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
                            UISegmentedControl.appearance().setTitleTextAttributes(
                                [.foregroundColor: colorScheme == .dark ? UIColor.lightGray : UIColor.darkGray],
                                for: .normal
                            )
                        }
                    }
                    .padding(.top, 32)
                    
                    // Formulario
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Email", systemImage: "envelope")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.orange)
                            TextField("Email", text: $email)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .foregroundColor(textColor)
                                .padding(12)
                                .background(fieldBackgroundColor)
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.3), lineWidth: 1.5))
                        }
                        
                        if isSignUp {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Name", systemImage: "person")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.orange)
                                TextField("Your name (optional)", text: $fullName)
                                    .foregroundColor(textColor)
                                    .padding(12)
                                    .background(fieldBackgroundColor)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.3), lineWidth: 1.5))
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Password", systemImage: "lock")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.orange)
                            SecureField("Minimum 6 characters", text: $password)
                                .foregroundColor(textColor)
                                .padding(12)
                                .background(fieldBackgroundColor)
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.3), lineWidth: 1.5))
                        }
                        
                        // Mensajes de error
                        if let error = authViewModel.errorMessage {
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Botón
                    Button(action: {
                        Task {
                            if isSignUp {
                                await authViewModel.register(
                                    email: email,
                                    password: password,
                                    fullName: fullName.isEmpty ? nil : fullName
                                )
                            } else {
                                await authViewModel.login(email: email, password: password)
                            }
                        }
                    }) {
                        if authViewModel.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text(isSignUp ? "Sign Up" : "Log In")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .foregroundColor(.white)
                                .background(Color.orange)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 24)
                    .disabled(authViewModel.isLoading)
                    
                    Spacer()
                }
            }
        }
    }
}

struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
            .environmentObject(AuthViewModel())
    }
}
