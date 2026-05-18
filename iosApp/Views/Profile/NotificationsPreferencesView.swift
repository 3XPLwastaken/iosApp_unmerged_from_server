//
//  NotificationsPreferencesView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/21/26.
//

import SwiftUI
import Shared

struct NotificationsPreferencesView: View {
    @State var selectedEventCategories: Set<EventType> = []
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: EventNotificationManager

    private var hasChanges: Bool {
        Set(notificationManager.notificationPreferences) != selectedEventCategories
    }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading) {
                    Text("Manage Notification Categories")
                        .bold()
                    Text("Categories selected will notify you for each event in that category 1 hour prior.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(15)
                .background {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray6))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                EventTypePickerView(selectedEventTypes: $selectedEventCategories, isMultiSelect: true)
                    .padding(.bottom, 50) // add extra padding on bottom for scrolling
                    .padding(.top, 15)
            }
            .contentMargins(10, for: .scrollContent)
            if hasChanges {
                VStack {
                    Spacer()
                    if #available(iOS 26.0, *) {
                        Button("Save Preferences") {
                            notificationManager.notificationPreferences = Array(selectedEventCategories)
                            dismiss()
                        }
                        .padding(.bottom, 15)
                        .buttonStyle(.glass)
                    } else {
                        Button("Save Preferences") {
                            notificationManager.notificationPreferences = Array(selectedEventCategories)
                            dismiss()
                        }
                        .padding(.bottom, 15)
                        .buttonStyle(.borderedProminent)
                    }
                }
                .transition(.move(edge: .bottom))
            }
        }
        .onAppear {
            selectedEventCategories = Set(notificationManager.notificationPreferences)
        }
        .animation(.bouncy, value: hasChanges)
        .navigationTitle("Notification Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        NotificationsPreferencesView(selectedEventCategories: [])
            .tint(.orange)
            .environmentObject(EventNotificationManager())
    }
}
