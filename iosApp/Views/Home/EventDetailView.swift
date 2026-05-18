//
//  EventDetailView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/13/25.
//

import SwiftUI
import Shared
import AlertToast
import MapKit

struct EventDetailView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var locationManager: LocationManager
    
    @Environment(\.dismiss) private var dismiss
    
    let event: Event
    
    @State private var toastConfig: ToastConfig? = nil
    @State private var isRedeemPressed = false
    @State private var isPresentingRedeemSheet = false
    @State private var isPresentingRewardsView = false
    @State private var userAlreadyRedeemed: Bool? = nil // loading = nil
    
    // TODO: make this like brennans system
    @State private var rewardId : String = "not starting"
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
//                Text("reward id: \(rewardId ?? "ID!?!?!")")
//                Text("reward id: \(rewardId ?? "ID!?!?!")")
//                Text("reward id: \(rewardId ?? "ID!?!?!")")
//                
//                Text("event id: \(event.id ?? "ID!?!?!")")
                headerSection
                
                statusSection
                
                // good request by seaver
                redeemSection
                
                locationSection
                
                rewardsSection
                
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 20)
        }
        .onAppear {
            if !locationManager.appHasLocationPerms {
                locationManager.requestLocationPermissions()
            }
            
            // load the rewards id really quick
            //event
            
            Task {
                await requestRewardsId()
            }
        }
        .sheet(isPresented: $isPresentingRedeemSheet) {
            RedemptionView(eventId: event.id, code: nil)
                .presentationDetents([.medium])
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Event Details")
        .navigationBarTitleDisplayMode(.inline)
        .toast(isPresenting: Binding(
            get: { toastConfig != nil },
            set: { if !$0 { toastConfig = nil } }
        )) {
            if let config = toastConfig {
                return AlertToast(displayMode: .hud, type: config.type, title: config.title, subTitle: config.subtitle)
            }
            return AlertToast(displayMode: .hud, type: .error(.red), title: "An error occurred")
        }
        .onAppear {
            Task {
                await checkIfUserRedeemedEvent()
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(event.name)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
            
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(.blue)
                Text(formatDate(event.startTime))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Image(systemName: "clock")
                    .foregroundColor(.blue)
                Text("\(formatTime(event.startTime)) - \(formatTime(event.endTime))")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            HStack {
                Image(systemName: event.type.toEventTypeInfo().iosIcon)
                    .foregroundColor(.blue)
                Text("\(event.type.toEventTypeInfo().title)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.top, 20)
    }
    
    private var statusSection: some View {
        HStack(spacing: 16) {
            HStack(spacing: 8) {
                if event.isLive {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                    Text("LIVE NOW")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                } else if event.isOver {
                    Circle()
                        .fill(Color.gray)
                        .frame(width: 8, height: 8)
                    Text("ENDED")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                } else {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 8, height: 8)
                    Text("UPCOMING")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(event.isLive ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
            )
            
            Spacer()

            Text(event.isLive ? "" : event.timeUntilEvent)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Location")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundColor(.red)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.locationName)
                            .font(.headline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                        
                        Button(action: openInMaps) {
                            Text("Get driving directions")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    Spacer()
                }
                
                Map {
                    UserAnnotation() // current user's location
                    
                    Marker("", coordinate: CLLocationCoordinate2D(
                        latitude: event.latitude,
                        longitude: event.longitude
                    ))
                    .tint(.red)
                    
                    MapCircle(
                        center: CLLocationCoordinate2D(
                            latitude: event.latitude,
                            longitude: event.longitude
                        ),
                        radius: event.radius
                    )
                    .foregroundStyle(.blue.opacity(0.3))
                    .stroke(.blue, lineWidth: 2)
                    .mapOverlayLevel(level: .aboveRoads)
                }
                .frame(height: 200)
                .cornerRadius(12)
                
                
                Divider()
                
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.blue)
                    
                    Text("You must be within \(Int(event.radius)) meters of this location to check in")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                }
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
            )
        }
    }
    
    private var redeemSection: some View {
        VStack(spacing: 16) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.1)) {
                    isRedeemPressed = true
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isRedeemPressed = false
                    }
                }
                
                isPresentingRedeemSheet = true
            }) {
                HStack {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.title2)
                        .foregroundColor(.white)
                    
                    Text("Redeem Event")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            .orange.gradient
                        )
                        .shadow(color: .orange.opacity(0.3), radius: 8, x: 0, y: 4)
                )
                .scaleEffect(isRedeemPressed ? 0.95 : 1.0)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(!event.isLive)
            .disabled(!locationManager.appHasLocationPerms)
            .disabled(userAlreadyRedeemed ?? true)
            .opacity(event.isLive ? 1.0 : 0.6)
            
            // ts code for the next ~40 lines is bad... (state hell)
            if event.isOver {
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.gray)
                    
                    Text("The event is over!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            } else if !event.isLive {
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.orange)
                    
                    Text("Check-in will be available when the event is live")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }
            
            if !locationManager.appHasLocationPerms {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.blue)
                    
                    Text("Please enable location permissions in Settings to redeem events")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }
            
            // show if loading user's redeemed events
            if userAlreadyRedeemed == nil {
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.gray)
                    
                    Text("Please wait...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }
            
            // show if they have already redeemed, if loading, don't display
            if userAlreadyRedeemed ?? false {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    
                    Text("You already redeemed this event!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var rewardsSection: some View {
        NavigationLink(destination: RewardsView.withTestData(eventName: event.name, rewardId: rewardId)) {
            HStack {
                Image(systemName: "gift.fill")
                    .font(.title2)
                    .foregroundColor(.orange)
                
                Text("View Rewards")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.orange)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.orange.opacity(0.4),
                                Color.orange.opacity(0.15)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatDate(_ isoString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        guard let date = formatter.date(from: isoString) else { return isoString }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .full
        return displayFormatter.string(from: date)
    }
    
    private func openInMaps() {
        let coordinate = CLLocationCoordinate2D(latitude: event.latitude, longitude: event.longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = event.locationName
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }
    
    private func formatTime(_ isoString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        guard let date = formatter.date(from: isoString) else { return isoString }
        
        let displayFormatter = DateFormatter()
        displayFormatter.timeStyle = .short
        return displayFormatter.string(from: date)
    }
    
    private func checkIfUserRedeemedEvent() async {
        let result = try! await EventsAPI.shared.getRedeemedEvents()
        handleApiResult(result, onSuccess: { response in
            let events = response as? [Event]
            
            userAlreadyRedeemed = events?.contains(where: { $0.id == event.id }) ?? true
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
    
    
    //todo: make this just use brennans system
    private func requestRewardsId() async -> String? {
        rewardId = "thing is new"
        let url = URL(string: DebugView.ipStatic + "/events/getRewardId/\(event.id)")
        var request = URLRequest(url: url!)
        request.httpMethod = "GET"
        
        rewardId = "url made"
        
        // we need an auth token to use the endpoint
        let userToken : String? = TokenProvider.shared.getToken()
        if (userToken == nil) {
            // sad
            rewardId = "token is dead"
            return nil;
        }
        
        request.setValue("Bearer \( userToken! )", forHTTPHeaderField: "Authorization")
        rewardId = "set bearer"
        
        // request the data now
        do {
            rewardId = "trying request"
            var (data, _) = try await URLSession.shared.data(for: request)
            
            print(String(data: data, encoding: .utf8) ?? "string could not be made.")
            rewardId = String(data: data, encoding: .utf8) ?? "server data could not be parsed."
            
            return rewardId
        } catch {
            rewardId = error.localizedDescription
        }
        
        return nil
    }
}
