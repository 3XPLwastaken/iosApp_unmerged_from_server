//
//  RedemptionManager.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/16/25.
//

import SwiftUI
import CoreLocation
import Shared

enum RedemptionError: Error {
    case Unauthenticated
}

@MainActor
class RedemptionManager: ObservableObject {
    @Published var isPresentingRedemptionSheet = false
    
    // presents redemption view and makes request to server
    func redeemEvent(id: String, code: String, locationManager: LocationManager, authManager: AuthManager) async throws -> OperationResult<RedeemResponse>  {
        if !authManager.isAuthenticated {
            throw RedemptionError.Unauthenticated
        }
        
        
        // make crap location if gps doesn't work
        let loc = try? locationManager.getLastKnownLocation()
        
        return try await EventsAPI.shared.redeemEvent(
            request: RedeemRequest(latitude: loc?.latitude ?? 0.0, longitude: loc?.longitude ?? 0.0, qrCode: code, userId: authManager.user!.id, eventId: id)
        )
    }
}
