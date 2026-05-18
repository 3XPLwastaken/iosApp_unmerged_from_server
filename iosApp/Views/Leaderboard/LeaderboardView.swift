//
//  LeaderboardView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/4/25.
//

import SwiftUI
import Shared
import AlertToast

struct LeaderboardView: View {
    @EnvironmentObject private var authManager: AuthManager
    
    @State private var leaderboard = [DisplayUser]()
    @State private var toastConfig: ToastConfig? = nil
    @State private var refreshTrigger = false
    @State private var userPosition: Int? = nil
    
    private var currentUser: DisplayUser? {
        leaderboard.first { $0.id == authManager.user?.id }
    }
    
    private var currentUserRank: Int? {
        guard let currentUser = currentUser else { return nil }
        return leaderboard.firstIndex(of: currentUser).map { $0 + 1 }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    
                    userStatsSection
                    
                    leaderboardSection
                }
                .padding(.horizontal)
                .id(refreshTrigger)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .onAppear {
                Task {
                    await fetchLeaderboard()
                    await fetchUserPosition()
                }
            }
        }
        .refreshable {
            await fetchLeaderboard()
            await fetchUserPosition()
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
            Text("Leaderboard")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("Top 25 people")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
    }
    
    private var userStatsSection: some View {
        VStack(spacing: 16) {
            Text("Your Stats")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 16) {
                StatCard(
                    title: "Your Rank",
                    value: userPosition != nil ? "#\(userPosition!)" : "Loading...",
                    icon: "trophy.fill",
                    color: .orange
                )
                
                StatCard(
                    title: "Your Points",
                    value: "\(((authManager.user?.points) ?? 0) - Int32(AuthManager.optimisticPointOffset))",
                    icon: "star.fill",
                    color: .yellow
                )
            }
        }
    }
    
    private var leaderboardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top People")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            
            
            if leaderboard.isEmpty {
                emptyStateView
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(Array(leaderboard.enumerated()), id: \.element.id) { index, user in
                        LeaderboardRowView(
                            user: user,
                            rank: index + 1,
                            isCurrentUser: user.id == authManager.user?.id
                        )
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "trophy.circle")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No leaderboard data")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("Check back later to see rankings!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }
    
    private func fetchLeaderboard() async {
        let result = try! await LeaderboardAPI.shared.getLeaderboard()
        handleApiResult(result, onSuccess: { response in
            let userArray = response as! [DisplayUser]
            
            leaderboard = userArray
            refreshTrigger.toggle()
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
    
    private func fetchUserPosition() async {
        guard let userId = authManager.user?.id else { return }
        
        let result = try! await LeaderboardAPI.shared.getUserPositionOnLeaderboard(id: userId)
        handleApiResult(result, onSuccess: { response in
            userPosition = response as? Int
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
}

struct LeaderboardRowView: View {
    let user: DisplayUser
    let rank: Int
    let isCurrentUser: Bool
    
    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .brown
        default: return .blue
        }
    }
    
    private var rankIcon: String {
        switch rank {
        case 1: return "crown.fill"
        case 2: return "medal.fill"
        case 3: return "medal.fill"
        default: return "number.circle.fill"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: rankIcon)
                    .foregroundColor(rankColor)
                    .font(.title3)
                
                Text("#\(rank)")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .frame(minWidth: 30, alignment: .leading)
            }
            
            HStack(spacing: 12) {
                ProfileIconView(name: user.name)
                    .frame(width: 40, height: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(user.name)
                        .font(.headline)
                        .fontWeight(isCurrentUser ? .bold : .medium)
                        .foregroundColor(.primary)
                    
                    if isCurrentUser {
                        Text("You")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .fontWeight(.semibold)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(user.points)")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("points")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isCurrentUser ? Color.orange.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                .stroke(isCurrentUser ? Color.orange.opacity(0.3) : Color.clear, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}
