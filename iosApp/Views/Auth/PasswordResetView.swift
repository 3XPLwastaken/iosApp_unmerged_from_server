//
//  PasswordResetView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 8/18/25.
//

import SwiftUI
import AlertToast
import Shared

struct PasswordResetView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var step: ResetStep = .request
    @State private var email: String = ""
    @State private var code: String = ""
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    @State private var isLoading: Bool = false
    @State private var toastConfig: ToastConfig?
    
    enum ResetStep {
        case request, verify, confirm
    }
    
    var body: some View {
        NavigationView {
            
            VStack(spacing: 24) {
                switch step {
                case .request: requestBody
                case .verify: verifyBody
                case .confirm: confirmBody
                }
            }
            .padding()
            .navigationTitle("Reset Password")
            .navigationBarTitleDisplayMode(.inline)
            .toast(isPresenting: Binding(
                get: { toastConfig != nil },
                set: { if !$0 { toastConfig = nil } }
            )) {
                if let config = toastConfig {
                    return AlertToast(displayMode: .hud, type: config.type,
                                      title: config.title, subTitle: config.subtitle)
                }
                return AlertToast(displayMode: .hud, type: .error(.red),
                                  title: "An error occurred")
            }
        }
    }
    
    
    var requestBody: some View {
        VStack(spacing: 16) {
            Text("Enter your account email to receive a reset code.")
                .multilineTextAlignment(.center)
            
            TextField("Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
            
            Button(action: requestCode) {
                buttonLabel("Send Reset Code")
            }
            .disabled(isLoading || email.isEmpty)
        }
    }
    
    var verifyBody: some View {
        VStack(spacing: 16) {
            Text("Enter the 6-digit code sent to \(email).")
                .multilineTextAlignment(.center)
            
            TextField("Verification Code", text: $code)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
            
            Button(action: verifyCode) {
                buttonLabel("Verify Code")
            }
            .disabled(isLoading || code.count != 6)
        }
    }
    
    var confirmBody: some View {
        VStack(spacing: 16) {
            SecureField("New Password", text: $newPassword)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
            
            SecureField("Confirm Password", text: $confirmPassword)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
            
            Button(action: confirmReset) {
                buttonLabel("Reset Password")
            }
            .disabled(isLoading || newPassword.isEmpty || confirmPassword.isEmpty)
        }
    }
        
    func buttonLabel(_ text: String) -> some View {
        HStack {
            if isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            } else {
                Text(text).bold()
            }
        }
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(isLoading ? Color.gray.opacity(0.5) : Color.blue)
        .foregroundColor(.white)
        .cornerRadius(12)
    }
    
    
    private func requestCode() {
        isLoading = true
        toastConfig = .loading("Sending reset code...")
        
        Task {
            do {
                let result = try await AuthAPI.shared.requestPasswordReset(
                    request: PasswordResetRequest(email: email)
                )
                
                switch onEnum(of: result) {
                case .success:
                    toastConfig = .success("Code Sent!", subtitle: "Check your email.")
                    withAnimation { step = .verify }
                case .error(let error):
                    handleError(error)
                }
            } catch {
                toastConfig = .error("Failed", subtitle: "Unexpected error")
            }
            isLoading = false
        }
    }
    
    private func verifyCode() {
        isLoading = true
        toastConfig = .loading("Verifying...")
        
        Task {
            do {
                let result = try await AuthAPI.shared.verifyPasswordReset(
                    request: PasswordResetVerify(email: email, code: code)
                )
                
                switch onEnum(of: result) {
                case .success:
                    toastConfig = .success("Verified!", subtitle: "Enter a new password.")
                    withAnimation { step = .confirm }
                case .error(let error):
                    handleError(error)
                }
            } catch {
                toastConfig = .error("Verification Failed", subtitle: "Unexpected error")
            }
            isLoading = false
        }
    }
    
    private func confirmReset() {
        guard newPassword == confirmPassword else {
            toastConfig = .error("Passwords Don't Match", subtitle: "Please re-enter.")
            return
        }
        
        guard InputValidation.shared.validatePassword(password: newPassword) else {
            toastConfig = .error("Weak Password", subtitle: "Use at least 8 characters.")
            return
        }
        
        isLoading = true
        toastConfig = .loading("Resetting password...")
        
        Task {
            do {
                let result = try await AuthAPI.shared.confirmPasswordReset(
                    request: PasswordResetConfirm(email: email, newPassword: newPassword)
                )
                
                handleApiResult(result, onSuccess: { _ in
                    toastConfig = .success("Password Reset!", subtitle: "You can now log in.")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        dismiss()
                    }
                }, onError: { error in
                    handleError(error)
                })
            } catch {
                toastConfig = .error("Reset Failed", subtitle: "Unexpected error")
            }
            isLoading = false
        }
    }
        
    private func handleError(_ error: OperationResultError) {
        toastConfig = .error(error.error.error, subtitle: error.error.message)
    }
}
