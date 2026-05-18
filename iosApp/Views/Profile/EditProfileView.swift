//
//  EditProfileView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/21/26.
//

import SwiftUI
import Shared
import AlertToast

struct EditProfileView: View {
    @EnvironmentObject private var authManager: AuthManager
    @Environment(\.dismiss) private var dismiss

    @State private var toastConfig: ToastConfig? = nil

    private var validChanges: Bool {
        newName != authManager.user.name || newEmail != authManager.user.email && InputValidation.shared.validateEmail(email: newEmail)
    }

    @State private var newName = ""
    @State private var newEmail = ""

    var body: some View {
        VStack {
            VStack(spacing: 16) {
                ProfileIconView(name: authManager.user!.name)
                    .frame(width: 100, height: 100)


                VStack(spacing: 4) {
                    Text(authManager.user!.name)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(authManager.user!.email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            List {
                Section("User Info") {
                    TextField("Name", text: $newName)
                    TextField("Email", text: $newEmail)
                }
            }

            if #available(iOS 26.0, *) {
                Button("Save Changes") {
                    Task {
                        await saveProfileChanges()
                    }
                    dismiss()
                }
                .padding(.bottom, 15)
                .buttonStyle(.glass)
                .disabled(!validChanges)
            } else {
                Button("Save Changes") {
                    Task {
                        await saveProfileChanges()
                    }
                    dismiss()
                }
                .padding(.bottom, 15)
                .buttonStyle(.borderedProminent)
                .disabled(!validChanges)
            }
        }
        .onAppear {
            newName = authManager.user.name
            newEmail = authManager.user.email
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
    }

    func saveProfileChanges() async {
        let user = authManager.user!
        let result = try! await UsersAPI.shared.putSelf(user: User(
            id: user.id,
            email: newEmail,
            hashedPassword: user.hashedPassword,
            googleId: user.googleId,
            appleId: user.appleId,
            name: newName,
            role: user.role,
            points: user.points)
        )

        handleApiResult(result) { user in
            authManager.user = user
            dismiss()
        } onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.description())
        }

    }
}

#Preview {
    EditProfileView()
}
