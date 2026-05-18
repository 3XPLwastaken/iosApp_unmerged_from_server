//
//  ProfileView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/29/25.
//

import SwiftUI
import Shared
import AlertToast

struct ProfileView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var locationManager: LocationManager

    
    @State private var leaderboardPosition: Int? = nil
    @State private var redeemedEvents: [Event]? = nil
    @State private var debugOpen : Bool = false
    
    @State private var toastConfig: ToastConfig? = nil
    
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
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
                    .padding(.top, 20)
                    
                    VStack(spacing: 16) {
                        Text("Your Points")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 8) {
                            Text("\((authManager.user?.points ?? 0) - Int32(AuthManager.optimisticPointOffset))")
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text("POINTS")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .tracking(2)
                        }
                        .padding(.vertical, 24)
                        .padding(.horizontal, 32)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color(.secondarySystemGroupedBackground))
                                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                        )
                    }
                    
                    // stats
                    userStats
                    
                    // buttons
                    profileButtons
                    
                    redeemedEventsList
                    
                    
                    
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGroupedBackground))
            .onAppear {
                Task {
                    await fetchLeaderboardPosition()
                    await fetchRedeemedEvents()
                    await authManager.refreshUser()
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
    }
    
    private var userStats: some View {
        HStack(spacing: 16) {
            if let position = leaderboardPosition {
                StatCard(
                    title: "Rank",
                    value: "#\(position)",
                    icon: "trophy.fill",
                    color: .orange
                )
            } else {
                StatCard(
                    title: "Rank",
                    value: "Loading...",
                    icon: "trophy.fill",
                    color: .orange
                )
            }
            
            StatCard(
                title: "Level",
                value: "\(((authManager.user?.points ?? 0) - Int32(AuthManager.optimisticPointOffset)) / 100 + 1)",
                icon: "star.fill",
                color: .yellow
            ).onTapGesture(count: 3) {
                debugOpen = true
            }
        }
    }
    
    private var redeemedEventsList: some View {
        Group {
            if let events = redeemedEvents {
                if !events.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Redeemed Events")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        LazyVStack(spacing: 12) {
                            ForEach(events, id: \.id) { event in
                                NavigationLink(destination: EventDetailView(event: event)) {
                                    EventCardView(event: event)
                                }
                            }
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )
                    }
                }
            } else {
                ProgressView()
            }
        }
    }
    
    
    private var profileButtons: some View {
        VStack(spacing: 12) {
            NavigationLink(destination: SettingsView()) {
                HStack {
                    Image(systemName: "gearshape.fill")
                        .foregroundColor(.blue)
                    Text("Settings")
                        .fontWeight(.medium)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if authManager.user.role == .admin {
                NavigationLink(destination: AdminView()) {
                    HStack {
                        Image(systemName: "gearshape.2.fill")
                            .foregroundColor(.blue)
                        Text("Admin Panel")
                            .fontWeight(.medium)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            // debug IP
            //authManager.user.role == .admin ||
            if (debugOpen) {
                NavigationLink(destination: AdminView()) {
                    HStack {
                        Image(systemName: "ant")
                            .foregroundColor(.blue)
                        Text("Debug Menu")
                            .fontWeight(.medium)
                        Spacer()
                        Image(systemName: "ant")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
    
    private func fetchLeaderboardPosition() async {
        let result = try! await LeaderboardAPI.shared.getUserPositionOnLeaderboard(id: authManager.user!.id)
        handleApiResult(result, onSuccess: { response in
            withAnimation {
                leaderboardPosition = response as? Int
            }
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
    
    private func fetchRedeemedEvents() async {
        let result = try! await EventsAPI.shared.getRedeemedEvents()
        handleApiResult(result, onSuccess: { events in
            redeemedEvents = events as? [Event]
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        )
    }
}


#Preview {
    ProfileView()
}
