//
//  RedemptionView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/16/25.
//

import SwiftUI
import Shared
import AlertToast
import AVFoundation
import CodeScanner

struct RedemptionView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var locationManager: LocationManager
    
    let eventId: String
    let code: String?
    
    @State private var event: Event! = nil // guaranteed since no ui using event appears until it's done loading
    @State private var loadingEvent = true
    
    @State private var toastConfig: ToastConfig? = nil
    @State private var showingQRScanner = false
    @State private var showingManualEntry = false
    @State private var isRedeeming = false
    @State private var hasRedeemed = false
    @State private var successfullyRedeemed = false
    @State private var errorMessage = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if !loadingEvent {
                        if !hasRedeemed {
                            redemptionMethodsSection
                        } else {
                            resultSection
                        }
                    } else {
                        ProgressView("Loading event...")
                            .frame(maxWidth: .infinity)
                    }
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Redeem Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingQRScanner) {
            QRScannerView { scannedCode in
                Task {
                    await redeemEvent(qrCode: scannedCode)
                }
            }
        }
        .sheet(isPresented: $showingManualEntry) {
            ManualRedemptionView { enteredCode in
                Task {
                    await redeemEvent(qrCode: enteredCode)
                }
            }
            .presentationDetents([.medium])
        }
        .onAppear {
            Task {
                let result = try await EventsAPI.shared.getEvent(id: eventId)

                handleApiResult(result, onSuccess: { response in
                    event = response
                    loadingEvent = false
                }, onError: { error in
                    print("could not find event or smth")
                })
            }

            if let code {
                Task {
                    await redeemEvent(qrCode: code)
                }
            }
        }
        .sensoryFeedback(.success, trigger: successfullyRedeemed)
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
    
    
    private var redemptionMethodsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Redemption Methods")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("\(event.name) | \(event.points) points")
                .font(.caption)
                .foregroundStyle(.secondary)
            
            VStack(spacing: 12) {
                Button(action: {
                    showingQRScanner = true
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.title2)
                            .foregroundColor(.white)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Scan QR Code")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                            
                            Text("Use your camera to scan the event QR code")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        
                        Spacer()
                        
                        Image(systemName: "camera")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 20)
                    .background(.orange)
                    .cornerRadius(12)
                    .shadow(color: .orange.opacity(0.3), radius: 10)
                }
                .disabled(isRedeeming)
                
                Button(action: {
                    showingManualEntry = true
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: "keyboard")
                            .font(.title2)
                            .foregroundColor(.orange)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Manual Entry")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.orange)
                            
                            Text("Enter a provided code manually")
                                .font(.caption)
                                .foregroundColor(.orange.opacity(0.8))
                        }
                        
                        Spacer()
                        
                        Image(systemName: "text.cursor")
                            .font(.title2)
                            .foregroundColor(.orange.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 20)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.orange, lineWidth: 2)
                    )
                }
                .disabled(isRedeeming)
            }
        }
    }
    
    private var resultSection: some View {
        VStack(alignment: .center, spacing: 20) {
            Image(systemName: successfullyRedeemed ? "checkmark.circle.fill" : "x.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(successfullyRedeemed ? .green : .red)
            
            Text(successfullyRedeemed ? "Successfully Redeemed!" : "Error redeeming")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text(successfullyRedeemed ? "You earned \(event.points) points from this event" : errorMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Done") {
                dismiss()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.orange)
            .foregroundColor(.white)
            .cornerRadius(12)
            .fontWeight(.semibold)
        }
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
    }
    
    private func redeemEvent(qrCode: String) async {
        guard !isRedeeming else { return }
        
        isRedeeming = true
        
        do {
            let loc = try locationManager.getLastKnownLocation()
            let result = try await EventsAPI.shared.redeemEvent(request: RedeemRequest(latitude: loc?.latitude ?? 0.0, longitude: loc?.longitude ?? 0.0, qrCode: qrCode, userId: authManager.user!.id, eventId: eventId))
            
            handleApiResult(result, onSuccess: { response in
                if response.success {
                    successfullyRedeemed = true
                } else {
                    toastConfig = .error(response.failureMessage)
                    errorMessage = response.failureMessage
                }
                
                hasRedeemed = true
            }, onError: { error in
                toastConfig = .error(error.error.error, subtitle: error.error.message)
                successfullyRedeemed = false
            })
            
            hasRedeemed = true
            
        } catch {
            toastConfig = .error("Redemption failed", subtitle: error.localizedDescription)
        }
        
        isRedeeming = false
    }
}

struct QRScannerView: View {
    let onCodeScanned: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var isPresentingErrorAlert = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Text("Scan QR Code")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Position the QR code within the frame")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                .padding(.horizontal)
                
                CodeScannerView(codeTypes: [.qr], showViewfinder: true) { result in
                    switch result {
                    case .success(let data):
                        onCodeScanned(extractCodeFromQRCode(data.string))
                        dismiss()
                        
                    case .failure(let error):
                        errorMessage = error.localizedDescription
                        isPresentingErrorAlert = true
                    }
                }
                .frame(height: 300)
                .padding(.horizontal)
                
                Text("Make sure the QR code is clearly visible and well-lit")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Spacer()
            }
            .alert("Error scanning QR Code", isPresented: $isPresentingErrorAlert, actions: {}, message: { Text(errorMessage) })
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func extractCodeFromQRCode(_ qrCode: String) -> String {
        if let url = URL(string: qrCode), let params = url.queryParameters, let code = params["code"] {
            return code
        }
        
        return "" // return no code to fail redemption
    }
}

struct ManualRedemptionView: View {
    let onCodeEntered: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var qrCode = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Text("Manual Entry")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Enter the QR code from the event")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                .padding(.horizontal)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("QR Code")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    TextField("Enter QR code", text: $qrCode)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .font(.system(.body, design: .monospaced))
                        .autocapitalization(.allCharacters)
                        .disableAutocorrection(true)
                    
                    Text("Enter the exact code displayed on the event's QR code")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal)
                
                Button("Redeem Event") {
                    onCodeEntered(qrCode)
                    dismiss()
                }
                .disabled(qrCode.isEmpty)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(qrCode.isEmpty ? Color.gray : Color.orange)
                .foregroundColor(.white)
                .cornerRadius(12)
                .fontWeight(.semibold)
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
