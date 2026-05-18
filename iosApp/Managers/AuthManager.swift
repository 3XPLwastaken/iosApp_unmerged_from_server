//
//  AuthManager.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/9/25.
//

import Foundation
import Shared
import KeychainSwift

// manages and loads saved state related to user authentication
// eg: stores jwt tokens and basic user info
@MainActor
class AuthManager: ObservableObject {
    
    @Published var isAuthenticated = false
    
    // true if the app is actively attemping to authenticate with the saved refresh token
    @Published var isAuthenticating = true
    
    // user is guaranteed to be non-nil as long as isAuthenticated is true
    @Published public var user: User! = nil
    
    private let refreshTokenKey = "refresh_token"
    private let accessTokenKey = "access_token"
    
    private let keychain = KeychainSwift()
    
    // TODO: disable this later
    public static var betaButtonEnabled = true
    
    // optimistic removal
    // incase if for whatever reason the order goes through but it's taking too long to remove points
    // from the user, just do it on the clientside until the api call goes through.
    public static var optimisticPointOffset = 0
    
    init() {
        checkAuthStatus()
    }
    
    func refreshUser() async {
        let result = try? await UsersAPI.shared.getSelf()
        
        switch onEnum(of: result) {
        case .success(let response):
            self.user = response.data!
            //self.user.role = .admin
        case .error, .none:
            break
        }
        
    }
    
    
    // checks saved state on launch and attempts to restore authentication w/ server
    private func checkAuthStatus() {
        if let refreshToken = keychain.get(refreshTokenKey),
           let accessToken = keychain.get(accessTokenKey) {
            
            TokenProvider.shared.setToken(token: accessToken)
            
            // try to fetch the latest user info with existing access token
            Task {
                let result = try? await UsersAPI.shared.getSelf()
                
                switch onEnum(of: result) {
                case .success(let response):
                    self.user = response.data!
                    self.isAuthenticated = true
                    self.isAuthenticating = false
                case .error, .none:
                    await refreshSession(refreshToken: refreshToken)
                }
            }
        } else {
            isAuthenticating = false
        }
    }
    
    func login(_ response: AuthResponse) {
        // save tokens
        keychain.set(response.token, forKey: accessTokenKey)
        keychain.set(response.refreshToken, forKey: refreshTokenKey)
        
        // save to TokenProvider for API calls
        TokenProvider.shared.setToken(token: response.token)
        
        // refresh state
        checkAuthStatus()
    }
    
    func logout() {
        // delete tokens
        keychain.delete(accessTokenKey)
        keychain.delete(refreshTokenKey)
        
        self.isAuthenticated = false
    }
    
    // attempts to refresh session using refresh token
    private func refreshSession(refreshToken: String) async {
        do {
            let refreshResponse = try await AuthAPI.shared.refresh(request: RefreshTokenRequest(refreshToken: refreshToken))
            switch onEnum(of: refreshResponse) {
            case .success(let authResponse):
                self.login(authResponse.data!)
            case .error:
                isAuthenticating = false
                isAuthenticated = false
            }
        } catch {
            self.logout()
        }
    }
}
