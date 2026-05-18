//
//  AuthView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/9/25.
//

import SwiftUI
import AlertToast
import Shared


struct AuthView: View {
    @EnvironmentObject private var authManager: AuthManager
    
    @State var isSignup = true
    @State var isLoading = false
    @State var isAwaitingVerification = false
    @State var isCustomServerPageOpen = false
    @State var isPresentingPasswordResetView = false
    @State var checkedCustomIP = false
    @State var showingDebug = false // remove
    @State var toastConfig: ToastConfig?
    
    // remove
    var screenSize = UIScreen.main.bounds
    
    // form fields
    @State var name = ""
    @State var email = ""
    @State var password = ""
    @State var verificationCode = ""
    
    var body: some View {
        // check if there is a custom ip before loading the app

            if authManager.isAuthenticating || checkedCustomIP {
                SplashScreenView()
                    .onAppear {
                        let ip = UserDefaults.standard.string(forKey: "customIP") ?? ""
                        SharedClientProvider.shared.changeIP(ip: ip)
                    }
            } else {
                authBody
            }
    }
    
    var authBody: some View {
        NavigationStack{
            ZStack {
                LinearGradient(colors: [Color.orange, Color.orange.opacity(0.6)],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 32) {
                        AuthHeaderView(isSignup: $isSignup, isCustomServerPageOpen: $isCustomServerPageOpen)
                        
                        if !isAwaitingVerification {
                            formBody
                            submitButton
                        } else {
                            verificationBody
                        }
                        
                        
                        Button(action: toggleAuthMode) {
                            HStack(spacing: 4) {
                                Text(isSignup ? "Already have an account?" : "Don't have an account?")
                                    .foregroundColor(.secondary)
                                
                                Text(isSignup ? "Sign In" : "Sign Up")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.blue)
                            }
                            .padding(.top, 10)
                        }
                        .disabled(isLoading)
                        
                        if !isSignup {
                            Button(action: {
                                isPresentingPasswordResetView = true
                            }) {
                                HStack(spacing: 4) {
                                    Text("Forgot your password?")
                                        .foregroundColor(.secondary)
                                    
                                    Text("Reset Password")
                                        .fontWeight(.semibold)
                                        .foregroundColor(.blue)
                                }
                            }
                            .disabled(isLoading)
                            .padding(.top, 2)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .fill(.ultraThickMaterial)
                            .shadow(color: .black.opacity(0.1), radius: 12, x: 0, y: 8)
                    )
                    .padding(.horizontal, 24)
                    .padding(.top, 40)
                }
                .overlay {
                    // toolbars didnt want to work with me, sorry :(
                    if DebugView.isRunningInTestEnviornment() {
                        VStack {
                            Button(action: {
                                showingDebug = true
                            }) {
                                Image(systemName: "ant")
                                    .resizable()
                                    .foregroundStyle(.white)
                                    .frame(
                                        width: 28, height: 28
                                    )
                                    .padding(.all, 25)
                            }
    //                        .background(.green)
                            .glassIfAvailable(cornerRadius: 1000, tint: .green.mix(with: .blue, by: 0.2))
                            .frame(
                                width: 80, height: 80
                            )
                            .position(
                                x: screenSize.width - 75,
                                y: screenSize.height - 130
                            )
                        }
                    }
                }
                .sheet(isPresented: $isPresentingPasswordResetView) {
                    PasswordResetView()
                        .presentationDetents([.medium])
                }
                .navigationDestination(isPresented: $showingDebug) {
                    DebugView()
                       // .presentationDetents([.medium])
                }
                .toast(isPresenting: Binding(
                    get: { toastConfig != nil },
                    set: { if !$0 { toastConfig = nil } }
                )) {
                    if let config = toastConfig {
                        return AlertToast(displayMode: .hud, type: config.type, title: config.title, subTitle: config.subtitle)
                    }
                    return AlertToast(displayMode: .hud, type: .error(.red), title: "An error occurred")
                }
//                .tint(.green)
            }
            .navigationDestination(isPresented: $isCustomServerPageOpen) {
                DebugView()
            }
        }
    }
    
    var verificationBody: some View {
        VStack(spacing: 16) {
            Text("Enter the 6-digit code sent to your email")
                .font(.headline)
                .multilineTextAlignment(.center)
            
            TextField("Verification Code", text: $verificationCode)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
            
            Button(action: verifyCode) {
                Text("Verify Code")
                    .bold()
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(verificationCode.count == 6 ? Color.blue : Color.gray.opacity(0.4))
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .disabled(verificationCode.count != 6)
        }
        .padding(.top)
    }
    
    var formBody: some View {
        VStack(spacing: 20) {
            Group {
                if isSignup {
                    TextField("Name", text: $name)
                        .textFieldStyle(.roundedBorder)
                }
                
                TextField("Email", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Password", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
    
    var submitButton: some View {
        Button(action: submitForm) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Text(isSignup ? "Create Account" : "Sign In")
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(isLoading ? Color.gray.opacity(0.5) : Color.blue)
            .foregroundColor(.white)
            .cornerRadius(16)
        }
        .disabled(isLoading)
        .disabled(isAwaitingVerification)
    }
    
    func toggleAuthMode() {
        withAnimation {
            isSignup.toggle()
        }
    }
    
    func submitForm() {
        // force server
        var _ = DebugView.changeIP(ip: "~")
        
        isLoading = true
        toastConfig = .loading(isSignup ? "Creating Account..." : "Signing In...")
        
        let validEmail = InputValidation.shared.validateEmail(email: email)
        let validPassword = InputValidation.shared.validatePassword(password: password)
        
        guard validEmail else {
            toastConfig = .error("Invalid Email", subtitle: "Please input a valid email.")
            isLoading = false
            return
        }
        
        guard validPassword || !isSignup else {
            toastConfig = .error("Weak Password", subtitle: "Create a password with >8 characters")
            isLoading = false
            return
        }
        
        if isSignup {
            sendVerify()
        } else {
            login()
        }
        
        isLoading = false
        
    }
    
    func verifyCode() {
        isLoading = true
        toastConfig = .loading("Verifying...")
        
        Task {
            // verify with code
            do {
                let result = try await AuthAPI.shared.verify(
                    request: VerifyRequest(email: email, code: verificationCode)
                )
                
                switch onEnum(of: result) {
                case .success:
                    toastConfig = .success("Verified!", subtitle: "You're all set. Logging in...")
                    
                    signup()
                case .error(let error):
                    handleAuthError(error)
                }
            } catch {
                toastConfig = .error("Verification Failed", subtitle: "An unexpected error occurred")
            }
            
            isLoading = false
        }
    }
    
    private func sendVerify() {
        performApiCall({ try await AuthAPI.shared.sendVerify(
            request: SendVerifyRequest(email: email)
        )}, onSuccess: { response in
            withAnimation {
                isAwaitingVerification = true
            }
            toastConfig = .success("Account created!", subtitle: "Please verify your email.")
        }, onError: { title, subtitle in
            toastConfig = .error(title, subtitle: subtitle)
        })
    }
    
    private func login() {
        performApiCall({ try await AuthAPI.shared.login(
            request: LoginRequest(email: email, password: password)
        )}, onSuccess: { response in
            toastConfig = .success("Welcome Back!", subtitle: "Redirecting...")
            
            handleAuthSuccess(response)
        }, onError: { title, subtitle in
            toastConfig = .error(title, subtitle: subtitle)
        })
    }
    
    private func signup() {
        performApiCall({ try await AuthAPI.shared.signup(
            request: SignupRequest(email: email, password: password, name: name)
        )}, onSuccess: { response in
            handleAuthSuccess(response)
        }, onError: { title, subtitle in
            toastConfig = .error(title, subtitle: subtitle)
        })
    }
    
    private func handleAuthSuccess(_ response: AuthResponse) {
        authManager.login(response)
        authManager.isAuthenticated = true
    }
    
    private func handleAuthError(_ error: OperationResultError) {
        toastConfig = .error(error.error.error, subtitle: error.error.message)
    }
}


#Preview {
    AuthView()
        .environmentObject(AuthManager())
}

