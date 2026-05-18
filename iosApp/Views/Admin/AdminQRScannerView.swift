//
//  AdminQRScannerView.swift
//  iosApp
//

import SwiftUI
import CodeScanner

struct AdminQRScannerView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var showingScannedBanner = false
    @State private var lastScannedCode = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                headerSection

                scannerSection

                Spacer()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Scan Redemption")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 6) {
            Text("Point camera at a user's QR code")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var scannerSection: some View {
        ZStack(alignment: .bottom) {
            CodeScannerView(codeTypes: [.qr], showViewfinder: true) { result in
                // TODO: POST scanned code to redemption validation endpoint when available
                if case .success(let data) = result {
                    lastScannedCode = data.string
                    withAnimation(.spring()) { showingScannedBanner = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { showingScannedBanner = false }
                    }
                }
            }
            .frame(height: 360)
            .cornerRadius(16)
            .padding(.horizontal, 20)

            if showingScannedBanner {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("QR Code Scanned")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        Text("Pending server validation")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 3)
                .padding(.horizontal, 32)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

#Preview {
    AdminQRScannerView()
}
