//
//  HomeView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/13/25.
//

import SwiftUI
import Shared
import AlertToast

struct HomeView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var notificationManager: EventNotificationManager

    @State private var events = [Event]()
    @State private var toastConfig: ToastConfig? = nil
    @State private var refreshTrigger = false
    @State private var leaderboardPosition: Int? = nil
    
    
    private var liveEvents: [Event] {
        events.filter { $0.isLive }
    }
    
    private var upcomingEvents: [Event] {
        events.filter { event in
            guard let hours = event.hoursUntilEvent() else { return false }
            return hours >= 0 && hours <= 48
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    
                    if !liveEvents.isEmpty {
                        eventSection(title: "Live Now", events: liveEvents, isLive: true)
                    }
                    
                    if !upcomingEvents.isEmpty {
                        eventSection(title: "Next 48 Hours", events: upcomingEvents, isLive: false)
                    }
                    
                    if liveEvents.isEmpty && upcomingEvents.isEmpty {
                        emptyStateView
                    }
                }
                .padding(.horizontal)
                .id(refreshTrigger)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .onAppear {
                Task {
                    await getLeaderboardPosition()
                    await fetchEvents()
                    await authManager.refreshUser()

                    notificationManager.recommitFutureNotifications(events)
                }
            }
        }
        .refreshable {
            await getLeaderboardPosition()
            await fetchEvents()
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
            if let user = authManager.user {
                Text("Welcome back, \(user.name)")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
            } else {
                Text("Welcome back")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
            }
            HStack {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.orange)
                    Text("\(authManager.user?.points ?? 0) points")
                        .font(.headline)
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                
                HStack {
                    Image(systemName: "trophy.fill")
                        .foregroundColor(.orange)
                    if let position = leaderboardPosition {
                        Text("#\(position)")
                            .font(.headline)
                            .foregroundColor(.primary)
                    } else {
                        Text("Loading...")
                            .font(.headline)
                            .foregroundColor(.primary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
            }
            
            
        }
        .padding(.top, 20)
    }
    
    private func eventSection(title: String, events: [Event], isLive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                if isLive {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text("LIVE")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                    }
                }
            }
            
            LazyVStack(spacing: 12) {
                ForEach(events, id: \.id) { event in
                    EventListRow(event: event)
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No upcoming events")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("Check back later for new events!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }
    
    private func fetchEvents() async {
        let result = try! await EventsAPI.shared.getEvents()
        handleApiResult(result, onSuccess: { response in
            let eventArray = response as! [Event]
            
            debugPrint(events)
            
            events = eventArray.sorted { $0.startTime < $1.startTime }
            refreshTrigger.toggle()
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
    
    private func getLeaderboardPosition() async {
        let result = try! await LeaderboardAPI.shared.getUserPositionOnLeaderboard(id: authManager.user!.id)
        handleApiResult(result, onSuccess: { response in
            leaderboardPosition = response as? Int
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
}
