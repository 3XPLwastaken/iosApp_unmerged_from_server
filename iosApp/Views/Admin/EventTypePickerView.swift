//
//  EventTypePickerView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 8/10/25.
//

import SwiftUI
import Shared

enum GenderFilter: String, CaseIterable {
    case all = "All"
    case boys = "Boys"
    case girls = "Girls"
}

struct EventTypePickerView: View {
    @Binding var selectedEventTypes: Set<EventType>
    let isMultiSelect: Bool
    
    @State private var genderFilter: GenderFilter = .all
    
    let eventTypeInfos: [EventTypeInfo] = EventModelsKt.allEventTypeInfos()
    
    private var filteredEventTypes: [EventTypeInfo] {
        switch genderFilter {
        case .all:
            return eventTypeInfos
        case .boys:
            return eventTypeInfos.filter { $0.title.contains("Boys") }
        case .girls:
            return eventTypeInfos.filter { $0.title.contains("Girls") }
        }
    }
    
    private let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 16)
    ]
    
    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                Picker("Filter", selection: $genderFilter) {
                    ForEach(GenderFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal)
            
            ScrollView {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(filteredEventTypes, id: \.eventType) { info in
                        EventTypeGridItem(
                            info: info,
                            isSelected: selectedEventTypes.contains(info.eventType),
                            action: {
                                toggleSelection(for: info.eventType)
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.8).combined(with: .opacity),
                            removal: .scale(scale: 0.8).combined(with: .opacity)
                        ))
                    }
                }
                .padding(.horizontal)
                .animation(.spring(response: 0.6, dampingFraction: 0.4), value: genderFilter)

            }
        }
    }
    
    private func toggleSelection(for eventType: EventType) {
        if isMultiSelect {
            if selectedEventTypes.contains(eventType) {
                selectedEventTypes.remove(eventType)
            } else {
                selectedEventTypes.insert(eventType)
            }
        } else {
            if selectedEventTypes.contains(eventType) {
                selectedEventTypes.removeAll()
            } else {
                selectedEventTypes = [eventType]
            }
        }
    }
}

struct EventTypeGridItem: View {
    let info: EventTypeInfo
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: info.iosIcon)
                    .font(.title2)
                    .frame(width: 40, height: 40)
                    .foregroundColor(isSelected ? .white : .primary)
                
                Text(info.title)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 80)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
