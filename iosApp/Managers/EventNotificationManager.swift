//
//  NotificationManager.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/21/26.
//

import Foundation
import Shared
import SwiftUI

@MainActor
class EventNotificationManager: ObservableObject {
    private let notificationCenter = UNUserNotificationCenter.current()
    private let calendar = Calendar.current
    private let defaults = UserDefaults.standard

    private let preferencesKey = "notificationPreferences"

    public var notificationPreferences: [EventType] {
        get {
            let stored = defaults.array(forKey: preferencesKey) as? [String] ?? []
            return stored.compactMap { name in
                EventType.allCases.first { $0.name == name }
            }
        }
        set {
            let names: [String] = newValue.map { String($0.name.description) }
            defaults.set(names as [NSString], forKey: preferencesKey)
        }
    }


    init() {
        // gain authorization for push notifications
        Task {
            do {
                try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                print("error gaining notification authorization: \(error)")
            }
        }
    }

    // recommits future notification times based on newly refreshed data
    func recommitFutureNotifications(_ events: [Event]) {
        notificationCenter.removeAllPendingNotificationRequests()

        let upcomingEvents = events
            .filter { $0.startDate > Date().addingTimeInterval(60 * 60) } // only events in next hour or later
            .filter { notificationPreferences.contains($0.type) } // only events in preferences
            .sorted { $0.startDate < $1.startDate }
            .prefix(64)

        for event in upcomingEvents {
            commitNotification(title: "\(event.name) begins in 1 hour!", body: "Go show your Tiger Pride!", date: event.startDate.addingTimeInterval(-60 * 60))
        }
    }

    // this will not recommit to userdefaults, it just updates the notification manager state
    func updatePreferences(notifiedEvents: [EventType]) {
        notificationPreferences = notifiedEvents
    }

    private func commitNotification(title: String, body: String, date: Date) {
        guard date > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let trigger = UNCalendarNotificationTrigger(dateMatching: calendar.dateComponents([.second, .minute, .hour, .day, .month, .year], from: date), repeats: false)

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        Task {
            do {
                try await notificationCenter.add(request)
            } catch {
                print("error commiting notification: \(error.localizedDescription)")
            }
        }
    }
}
