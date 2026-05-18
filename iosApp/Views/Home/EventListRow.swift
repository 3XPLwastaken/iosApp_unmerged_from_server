//
//  EventListRow.swift
//  iosApp
//

import SwiftUI
import Shared

struct EventListRow: View {
    let event: Event

    var body: some View {
        NavigationLink(destination: EventDetailView(event: event)) {
            EventCardView(event: event)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
