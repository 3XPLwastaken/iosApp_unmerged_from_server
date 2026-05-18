//
//  CalendarView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/4/25.
//

import SwiftUI
import Shared
import AlertToast
import HorizonCalendar

struct CalendarView: View {
    @EnvironmentObject private var authManager: AuthManager
    
    @State private var events = [Event]()
    @State private var toastConfig: ToastConfig? = nil
    @State private var refreshTrigger = false
    @State var selectedDate: Date? = Date.now

    private let calendar = Calendar.current

    private var eventsForSelectedDate: [Event] {
        eventsOnDate(selectedDate ?? Date.now)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    
                    calendarSection
                    
                    Group {
                        if !eventsForSelectedDate.isEmpty {
                            eventSection
                                .transition(.move(edge: .leading).combined(with: .opacity))
                        } else {
                            emptyStateView
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                    .animation(.easeInOut(duration: 0.4), value: eventsForSelectedDate.isEmpty)
                }
                .padding(.horizontal)
                .id(refreshTrigger)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .onAppear {
                Task {
                    await fetchEvents()
                }
            }
        }
        .refreshable {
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
            Text("Event Calendar")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("Select a date to view events")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
    }

    // i love modifiers they make me feel satisfied
    private var calendarSection: some View {
        VStack(spacing: 0) {
            CalendarViewRepresentable(visibleDateRange: Date.now...Date.now.addingTimeInterval(60 * 60 * 24 * 120), monthsLayout: .vertical, dataDependency: nil)
                .days { day in
                    Text("\(day.day)")
                        .font(.system(size: 18))
                        .foregroundColor(Color(UIColor.label))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(backgroundColor(day) ?? Color.clear)
                        }
                }
                .onDaySelection { day in
                    selectedDate = calendar.date(from: day.components)
                }
                .interMonthSpacing(24)
                .verticalDayMargin(8)
                .horizontalDayMargin(8)
                .layoutMargins(.init(top: 8, leading: 8, bottom: 8, trailing: 8))
                .frame(height: 300)
                .background(Color(.secondarySystemGroupedBackground))
                .shadow(radius: 8)
        }
    }
    
    private var eventSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Events for \(selectedDate!, formatter: dateFormatter)")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(eventsForSelectedDate.count) event\(eventsForSelectedDate.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
            }
            
            LazyVStack(spacing: 12) {
                ForEach(eventsForSelectedDate.sorted { $0.startTime < $1.startTime }, id: \.id) { event in
                    EventListRow(event: event)
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.minus")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No events on this date")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("Try selecting a different date")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }

    private func eventsOnDate(_ date: Date) -> [Event] {
        events.filter { event in
            calendar.isDate(event.startDate ?? Date.now, inSameDayAs: date)
        }
    }

    private func backgroundColor(_ day: DayComponents) -> Color? {
        guard let date = calendar.date(from: day.components) else { return nil }

        if eventsOnDate(date).count > 0 {
            return .secondary.opacity(0.5)
        }

        if date == selectedDate {
            return .primary.opacity(0.5)
        }

        return nil
    }

    private func fetchEvents() async {
        let result = try! await EventsAPI.shared.getEvents()
        handleApiResult(result, onSuccess: { response in
            let eventArray = response as! [Event]
            
            events = eventArray.sorted { $0.startTime < $1.startTime }
            refreshTrigger.toggle()
        }, onError: { error in
            toastConfig = .error(error.error.error, subtitle: error.error.message)
        })
    }
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter
    }
}
