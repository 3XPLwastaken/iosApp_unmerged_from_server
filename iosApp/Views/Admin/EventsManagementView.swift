//
//  EventsManagementView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/4/25.
//

import SwiftUI
import Shared
import AlertToast
import MapKit
import CoreImage.CIFilterBuiltins // ??? i love swift

struct EventsManagementView: View {
    @State private var events = [Event]()
    @State private var toastConfig: ToastConfig? = nil
    @State private var refreshTrigger = false
    @State private var showingAddEvent = false
    @State private var selectedEvent: Event? = nil
    @State private var showingDeleteAlert = false
    @State private var eventToDelete: Event? = nil
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
                
                eventsListSection
            }
            .padding(.horizontal)
            .id(refreshTrigger)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Manage Events")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showingAddEvent = true
                }) {
                    Image(systemName: "plus")
                }
            }
        }
        .onAppear {
            Task {
                await fetchEvents()
            }
        }
        .refreshable {
            await fetchEvents()
        }
        .sheet(isPresented: $showingAddEvent) {
            EventFormView(event: nil) { _ in
                Task {
                    await fetchEvents()
                }
            }
        }
        .sheet(item: $selectedEvent) { event in
            EventFormView(event: event) { _ in
                Task {
                    await fetchEvents()
                }
            }
        }
        .alert("Delete Event", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let event = eventToDelete {
                    Task {
                        await deleteEvent(event)
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete \(eventToDelete?.name ?? "this event")? This will also delete it from each user's history.")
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
            Text("Events")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("\(events.count) events total")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
    }
    
    private var eventsListSection: some View {
        LazyVStack(spacing: 12) {
            ForEach(events, id: \.id) { event in
                EventManagementRowView(event: event) {
                    selectedEvent = event
                } onDelete: {
                    eventToDelete = event
                    showingDeleteAlert = true
                }
            }
        }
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
    
    private func deleteEvent(_ event: Event) async {
        do {
            _ = try await EventsAPI.shared.deleteEvent(id: event.id)
            await fetchEvents()
            toastConfig = .success("Event deleted successfully")
        } catch {
            toastConfig = .error("Failed to delete event", subtitle: error.localizedDescription)
        }
    }
}

struct EventManagementRowView: View {
    let event: Event
    let onEdit: () -> Void
    let onDelete: () -> Void
    @State private var showingQRCode = false
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                
                Text(event.locationName)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption)
                            .foregroundColor(.blue)
                        Text(event.startDate!.formatted(date: .numeric, time: .omitted))
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                        Text("\(event.points) pts")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Button(action: { showingQRCode = true }) {
                    Image(systemName: "qrcode")
                        .font(.caption)
                        .foregroundColor(.purple)
                        .frame(width: 32, height: 32)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                }
                
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .frame(width: 32, height: 32)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        .sheet(isPresented: $showingQRCode) {
            QRCodeDisplayView(event: event)
        }
    }
}

struct EventFormView: View {
    let event: Event?
    let onSave: (Event) -> Void
    
    @State private var name = ""
    @State private var locationName = ""
    @State private var longitude = -88.32263881420702
    @State private var latitude = 42.236824479388524
    @State private var radius = 100.0
    @State private var points = 0
    @State private var startTime = Date()
    @State private var endTime = Date()
    @State private var selectedEventType: Set<EventType> = [.bFootball]
    @State private var showingEventTypePicker = false
    
    @State private var isLoading = false
    @State private var toastConfig: ToastConfig? = nil
    
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 42.236824479388524, longitude: -88.32263881420702),
        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )
    
    @Environment(\.dismiss) private var dismiss
    
    private var isEditing: Bool {
        event != nil
    }
    
    private var selectedCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    private var currentEventType: EventType {
        selectedEventType.first ?? .bFootball
    }
    
    private var previewEvent: Event {
        Event(
            id: event?.id ?? UUID().uuidString,
            name: name.isEmpty ? "New Event" : name,
            locationName: locationName.isEmpty ? "Event Location" : locationName,
            latitude: latitude,
            longitude: longitude,
            radius: radius,
            startTime: startTime.ISO8601Format(.iso8601WithTimeZone(includingFractionalSeconds: true)),
            endTime: endTime.ISO8601Format(.iso8601WithTimeZone(includingFractionalSeconds: true)),
            qrCode: "",
            points: Int32(points),
            type: currentEventType
        )
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                VStack {
                    EventCardView(event: previewEvent)
                        .padding(15)
                        .padding(.bottom, 7)
                    Text("EVENT PREVIEW")
                        .font(.caption)
                        .fontDesign(.monospaced)
                }
                
                Form {
                    Section("Event Information") {
                        TextField("Name", text: $name)
                        TextField("Location Name", text: $locationName)
                        
                        HStack {
                            Text("Event Type")
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            Button(action: {
                                showingEventTypePicker = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: currentEventType.toEventTypeInfo().iosIcon)
                                        .foregroundColor(.blue)
                                    
                                    Text(currentEventType.toEventTypeInfo().title)
                                        .foregroundColor(.blue)
                                        .fontWeight(.medium)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        
                        Stepper("Points: \(points)", value: $points, in: 0...20)
                    }
                    
                    locationSection
                    
                    Section("Schedule") {
                        DatePicker("Start Time", selection: $startTime, displayedComponents: [.date, .hourAndMinute])
                        DatePicker("End Time", selection: $endTime, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                .navigationTitle(isEditing ? "Edit Event" : "Add Event")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                    
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Save") {
                            Task {
                                await saveEvent()
                            }
                        }
                        .disabled(isLoading || name.isEmpty || locationName.isEmpty || startTime >= endTime)
                    }
                }
                .onAppear {
                    setupInitialValues()
                }
                .sheet(isPresented: $showingEventTypePicker) {
                    NavigationView {
                        EventTypePickerView(selectedEventTypes: $selectedEventType, isMultiSelect: false)
                            .navigationTitle("Select Event Type")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .navigationBarTrailing) {
                                    Button("Done") {
                                        showingEventTypePicker = false
                                    }
                                }
                            }
                    }
                    .presentationDetents([.large])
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
    
    private var locationSection: some View {
        Section("Location") {
            MapReader { reader in
                Map {
                    Marker("Event Location", coordinate: selectedCoordinate)
                    
                    MapCircle(center: selectedCoordinate, radius: radius)
                        .foregroundStyle(.blue.opacity(0.3))
                        .mapOverlayLevel(level: .aboveRoads)
                }
                .onTapGesture { screenPoint in
                    if let coordinate = reader.convert(screenPoint, from: .local) {
                        handleMapTap(at: coordinate)
                    }
                }
            }
            .frame(height: 250)
            .cornerRadius(12)
            
            radiusSlider
        }
    }
    
    private var radiusSlider: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "location.circle")
                    .foregroundColor(.blue)
                    .font(.title3)
                
                Text("Geofence Radius")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text("\(Int(radius))m")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(6)
            }
            
            Slider(
                value: $radius,
                in: 20...300,
                step: 10
            ) {
                Text("Radius")
            } minimumValueLabel: {
                Text("20m")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } maximumValueLabel: {
                Text("300m")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .tint(.blue)
        }
        .padding(.vertical, 8)
    }
    
    private func setupInitialValues() {
        if let event = event {
            name = event.name
            locationName = event.locationName
            latitude = event.latitude
            longitude = event.longitude
            radius = event.radius
            points = Int(event.points)
            startTime = event.startDate!
            endTime = event.endDate!
            selectedEventType = [event.type]
            
            mapRegion.center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        } else {
            endTime = startTime.addingTimeInterval(3600)
        }
    }
    
    private func handleMapTap(at location: CLLocationCoordinate2D) {
        latitude = location.latitude
        longitude = location.longitude
        mapRegion.center = location
    }
    
    private func saveEvent() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let eventToSave = Event(
                id: event?.id ?? UUID().uuidString,
                name: name,
                locationName: locationName,
                latitude: latitude,
                longitude: longitude,
                radius: radius,
                startTime: startTime.ISO8601Format(.iso8601WithTimeZone(includingFractionalSeconds: true)),
                endTime: endTime.ISO8601Format(.iso8601WithTimeZone(includingFractionalSeconds: true)),
                qrCode: EventsAPI.shared.generateEventCode(),
                points: Int32(points),
                type: currentEventType
            )
            
            if isEditing {
                _ = try await EventsAPI.shared.updateEvent(idToUpdate: event!.id, updatedEvent: eventToSave)
            } else {
                _ = try await EventsAPI.shared.createEvent(event: eventToSave)
            }
            
            onSave(eventToSave)
            dismiss()
        } catch {
            toastConfig = .error("Failed to save event", subtitle: error.localizedDescription)
        }
    }
}

struct QRCodeDisplayView: View {
    let event: Event
    @State private var qrCodeImage: UIImage?
    @State private var isLoading = true
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text(event.name)
                            .font(.title2)
                            .fontWeight(.semibold)
                            .multilineTextAlignment(.center)
                        
                        Text(event.locationName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Text(event.startDate!.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    .padding(.horizontal)
                    
                    if isLoading {
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.2)
                            Text("Generating QR Code...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 250, height: 250)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                    } else if let qrImage = qrCodeImage {
                        VStack(spacing: 16) {
                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 250, height: 250)
                                .background(Color.white)
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                            
                            shareButton
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How to use:")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top, spacing: 12) {
                                Text("1.")
                                    .fontWeight(.medium)
                                Text("Share or print this QR code")
                            }
                            
                            HStack(alignment: .top, spacing: 12) {
                                Text("2.")
                                    .fontWeight(.medium)
                                Text("Display it at the event location")
                            }
                            
                            HStack(alignment: .top, spacing: 12) {
                                Text("3.")
                                    .fontWeight(.medium)
                                Text("Attendees scan the code to check in")
                            }
                        }
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Event QR Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            generateQRCode()
        }
    }
    
    private var shareButton: some View {
        Group {
            if let qrImage = qrCodeImage {
                ShareLink(item: Image(uiImage: qrImage), preview: SharePreview("Superfan QR Code", image: Image(uiImage: qrImage))) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Share")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.blue)
                    .cornerRadius(8)
                }
            } else {
                EmptyView()
            }
        }
    }
    
    private func generateQRCode() {
        Task {
            do {
                let qrURL = EventsAPI.shared.generateEventURL(event: event)
                
                await MainActor.run {
                    self.qrCodeImage = generateQRCodeImage(from: qrURL)
                    self.isLoading = false
                }
            }
        }
    }
    
    private func generateQRCodeImage(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        
        if let outputImage = filter.outputImage {
            // image scaled for better quality
            let scaleX = 1000 / outputImage.extent.size.width
            let scaleY = 1000 / outputImage.extent.size.height
            let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
            
            if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                return UIImage(cgImage: cgImage)
            }
        }
        
        return nil
    }
}

struct MapPin: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
}
