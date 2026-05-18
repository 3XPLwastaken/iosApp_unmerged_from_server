//
//  SettingsView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/20/26.
//

import SwiftUI

// placeholder
struct SettingsView: View {
    @EnvironmentObject private var authManager: AuthManager

    var body: some View {
        Form {
            Section("Account") {
                NavigationLink(destination: EditProfileView()) {
                    HStack {
                        Image(systemName: "person.circle")
                        Text("Edit Profile")
                    }
                }

                NavigationLink(destination: ChangePasswordView()) {
                    HStack {
                        Image(systemName: "key")
                        Text("Change Password")
                    }
                }
            }

            Section("Preferences") {
                NavigationLink(destination: NotificationsPreferencesView()) {
                    HStack {
                        Image(systemName: "bell")
                        Text("Notifications")
                    }
                }
            }

            Section("Support") {
                NavigationLink {
                    Form {
                        Section("Contact") {
                            Text("For help and support regarding app or account issues, please contact the project maintainer at:")
                            Link("brennan.reinhard27@d155.org", destination: URL(string: "mailto:brennan.reinhard27@d155.org")!)
                        }
                    }
                    .navigationTitle("Help & Support")
                } label: {
                    HStack {
                        Image(systemName: "questionmark.circle")
                        Text("Help & Support")
                    }
                }

                NavigationLink(destination: AboutView()) {
                    HStack {
                        Image(systemName: "info.circle")
                        Text("About")
                    }
                }
            }

            Section {
                Button("Sign Out") {
                    authManager.logout()
                }
                .foregroundColor(.red)
            }
        }

        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
