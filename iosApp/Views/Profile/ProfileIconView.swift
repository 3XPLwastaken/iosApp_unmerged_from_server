//
//  ProfileIconView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/1/25.
//

import SwiftUI

struct ProfileIconView: View {
    let name: String
    
    var body: some View {
        ZStack {
            Circle()
                .fill(.orange.gradient)
            
            if name.count > 0 {
                Text("\(name.prefix(1))")
                    .foregroundStyle(.white)
                    .font(.system(size: 1000, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.01)
                    .lineLimit(1)
            } else {
                Image(systemName: "person.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.all, 30)
                    .foregroundStyle(.white)
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        ProfileIconView(name: "Test User")
            .frame(width: 50, height: 50)
    }
    .padding()
}
