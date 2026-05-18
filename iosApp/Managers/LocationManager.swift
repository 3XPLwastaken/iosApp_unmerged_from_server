//
//  LocationManager.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/13/25.
//

import SwiftUI
import CoreLocation

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var appHasLocationPerms = false
    
    override init() {
        super.init()
        
        manager.delegate = self
        manager.startUpdatingLocation()
    }
    
    func hasLocationPermissions() -> Bool {
        let status = manager.authorizationStatus
        
        return status != .authorizedWhenInUse
    }
    
    func requestLocationPermissions() {
        manager.requestWhenInUseAuthorization()
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            appHasLocationPerms = true
        default:
            appHasLocationPerms = false
        }
    }
    
    func getLastKnownLocation() throws -> CLLocationCoordinate2D?  {
        return manager.location?.coordinate
    }
}
