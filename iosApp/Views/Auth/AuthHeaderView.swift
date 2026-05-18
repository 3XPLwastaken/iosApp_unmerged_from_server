//
//  AuthHeaderView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/9/25.
//

import SwiftUI

struct AuthHeaderView: View {
    @Binding var isSignup: Bool
    @Binding var isCustomServerPageOpen: Bool
    
    var body: some View {
        VStack {
            Image("Tiger")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 100, height: 100)
                .onTapGesture(count: 3) {
                    isCustomServerPageOpen = true
                }
            
            VStack {
                Text(isSignup ? "Create Account" : "Welcome Back")
                    .font(.system(size: 28, weight: .bold))
                Text(isSignup ? "Sign up to continue" : "Sign in to continue")
            }
        }
    }
}

#Preview {
    AuthHeaderView(isSignup: .constant(true), isCustomServerPageOpen: .constant(false))
}
