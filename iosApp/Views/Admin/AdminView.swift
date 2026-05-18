//
//  AdminViews.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/4/25.
//

import SwiftUI
import Shared
import AlertToast

struct AdminView: View {
    @State private var showingQRScanner = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection

                adminOptionsSection
            }
            .padding(.horizontal)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showingQRScanner) {
            AdminQRScannerView()
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Admin Panel")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text("Manage users and events")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
    }

    private var adminOptionsSection: some View {
        VStack(spacing: 16) {
            NavigationLink(destination: UsersManagementView()) {
                AdminOptionCard(
                    title: "Manage Users",
                    icon: "person.3.fill",
                    color: .blue
                )
            }
            .buttonStyle(PlainButtonStyle())

            NavigationLink(destination: EventsManagementView()) {
                AdminOptionCard(
                    title: "Manage Events",
                    icon: "calendar.badge.plus",
                    color: .green
                )
            }
            .buttonStyle(PlainButtonStyle())

            // unused
            Button(action: { showingQRScanner = true }) {
                AdminOptionCard(
                    title: "Scan Redemptions",
                    icon: "qrcode.viewfinder",
                    color: .orange
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

struct AdminOptionCard: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .cornerRadius(10)

            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)


            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}
