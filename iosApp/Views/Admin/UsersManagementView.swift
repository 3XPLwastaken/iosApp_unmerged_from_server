//
//  UsersManagementView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/4/25.
//

import SwiftUI
import Shared
import AlertToast

struct UsersManagementView: View {
    @State private var users = [User]()
    @State private var userSearchQuery = ""
    @State private var toastConfig: ToastConfig? = nil
    @State private var refreshTrigger = false
    @State private var showingAddUser = false
    @State private var selectedUser: User? = nil
    @State private var showingDeleteAlert = false
    @State private var userToDelete: User? = nil

    @State private var sortingMethod: UserSortMethod = .name
    @State private var sortingDirection: UserSortDirection = .ascending

    private var filteredUsers: [User] {
        if !userSearchQuery.isEmpty {
            sortedUsers.filter { $0.name.lowercased().contains(userSearchQuery.lowercased()) }
        } else {
            sortedUsers
        }
    }

    private var sortedUsers: [User] {
        let sorted: [User]

        switch sortingMethod {
        case .name:
            sorted = users.sorted { $0.name.lowercased() < $1.name.lowercased() }
        case .points:
            sorted = users.sorted { $0.points < $1.points }
        }

        return sortingDirection == .ascending ? sorted : sorted.reversed()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
                
                usersListSection
            }
            .padding(.horizontal)
            .id(refreshTrigger)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Manage Users")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $userSearchQuery, prompt: "Search users")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Menu {
                    Section {
                        Button(action: { sortingDirection = .ascending }) {
                            if sortingDirection == .ascending {
                                Image(systemName: "checkmark")
                            }
                            Text("Ascending")
                        }
                        Button(action: { sortingDirection = .descending }) {
                            if sortingDirection == .descending{
                                Image(systemName: "checkmark")
                            }
                            Text("Descending")
                        }
                    }

                    Section {
                        Button(action: { sortingMethod = .name }) {
                            HStack {
                                if sortingMethod == .name {
                                    Image(systemName: "checkmark")
                                }
                                Text("Name")
                            }
                        }
                        Button(action: { sortingMethod = .points }) {
                            if sortingMethod == .points {
                                Image(systemName: "checkmark")
                            }
                            Text("Points")
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }

                Button(action: {
                    showingAddUser = true
                }) {
                    Image(systemName: "plus")
                }
            }
        }
        .onAppear {
            Task {
                await fetchUsers()
            }
        }
        .refreshable {
            await fetchUsers()
        }
        .sheet(isPresented: $showingAddUser) {
            UserFormView(user: nil) { _ in
                Task {
                    await fetchUsers()
                }
            }
        }
        .sheet(item: $selectedUser) { user in
            UserFormView(user: user) { _ in
                Task {
                    await fetchUsers()
                }
            }
        }
        .alert("Delete User", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let user = userToDelete {
                    Task {
                        await deleteUser(user)
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete \(userToDelete?.name ?? "this user")? This action cannot be undone.")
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
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Users")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("\(filteredUsers.count) users total")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
    }
    
    private var usersListSection: some View {
        LazyVStack(spacing: 12) {
            ForEach(filteredUsers, id: \.id) { user in
                UserRowView(user: user) {
                    selectedUser = user
                } onDelete: {
                    userToDelete = user
                    showingDeleteAlert = true
                }
            }
        }
    }
    
    private func fetchUsers() async {
        do {
            users = try await UsersAPI.shared.getUsers()
            refreshTrigger.toggle()
        } catch {
            toastConfig = .error("Failed to load users", subtitle: error.localizedDescription)
        }
    }
    
    private func deleteUser(_ user: User) async {
        do {
            _ = try await UsersAPI.shared.deleteUser(id: user.id)
            await fetchUsers()
            toastConfig = .success("User deleted successfully")
        } catch {
            toastConfig = .error("Failed to delete user", subtitle: error.localizedDescription)
        }
    }
}

struct UserRowView: View {
    let user: User
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            ProfileIconView(name: user.name)
                .frame(width: 50, height: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text(user.email)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("\(user.points) points")
                    .font(.caption)
                    .foregroundColor(.blue)
                    .fontWeight(.medium)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                // TODO: editing w/ sheet is buggy, fix
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .frame(width: 32, height: 32)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}


struct UserFormView: View {
    let user: User?
    let onSave: (User) -> Void
    
    @State private var name = ""
    @State private var email = ""
    @State private var points = 0
    @State private var password = ""
    @State private var showingSetPasswordView = false
    @State private var newPassword = ""

    @State private var isAdmin = false
    
    @State private var isLoading = false
    @State private var toastConfig: ToastConfig? = nil
    
    @Environment(\.dismiss) private var dismiss
    
    var isEditing: Bool {
        user != nil
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("User Information") {
                    TextField("Name", text: $name)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    
                    if !isEditing {
                        SecureField("Password", text: $password)
                    }
                    
                    Stepper("Points: \(points)", value: $points, in: 0...10000)
                    
                    Toggle("Admin Permissions", isOn: $isAdmin)   
                  
                    Button("Reset Password", action: { showingSetPasswordView = true })
                }
            }
            .navigationTitle(isEditing ? "Edit User" : "Add User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await saveUser()
                        }
                    }
                    .disabled(isLoading || name.isEmpty || email.isEmpty || (!isEditing && password.isEmpty))
                }
            }
            .sheet(isPresented: $showingSetPasswordView) {
                Group {
                    Text("Reset Password")
                        .font(.caption)
                        .monospaced()
                    SecureField("New Password", text: $newPassword)
                    
                    Button("Submit") {
                        Task {
                            do {
                                let result = try await UsersAPI.shared.resetPassword(request: PasswordResetConfirm(email: email, newPassword: newPassword))
                                
                                handleApiResult(result, onSuccess: { _ in
                                    showingSetPasswordView = false
                                }, onError: { _ in
                                    toastConfig = .error("Could not reset user password.")
                                })
                            } catch {
                                toastConfig = .error("Could not reset user password.")
                            }
                        }
                    }
                }
                .padding()
                .presentationDetents([.medium])
            }
            .onAppear {
                if let user = user {
                    name = user.name
                    email = user.email
                    points = Int(user.points)
                    isAdmin = user.role == .admin
                }
            }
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
    
    private func saveUser() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let userToSave = User(
                id: user?.id ?? UUID().uuidString,
                email: email,
                hashedPassword: password.isEmpty ? nil : password,
                googleId: nil,
                appleId: nil,
                name: name,
                role: isAdmin ? .admin : .user,
                points: Int32(points)
            )
            
            if isEditing {
                _ = try await UsersAPI.shared.updateUser(idToUpdate: user!.id, updatedUser: userToSave)
            } else {
                _ = try await UsersAPI.shared.createUser(user: userToSave)
            }
            
            onSave(userToSave)
            dismiss()
        } catch {
            toastConfig = .error("Failed to save user", subtitle: error.localizedDescription)
        }
    }
}


enum UserSortMethod {
    case name
    case points
}

enum UserSortDirection {
    case ascending
    case descending
}
