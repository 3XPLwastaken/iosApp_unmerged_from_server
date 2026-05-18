//
//  SplashScreenView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/20/26.
//

import SwiftUI

struct SplashScreenView: View {
    var body: some View {
        HStack {
            Image("Tiger")
                .resizable()
                .frame(width: 70, height: 70)
                .scaledToFit()

            VStack(alignment: .leading, spacing: -5) {
                Text("CLC")
                    .font(.system(size: 15, weight: .bold))
                Text("Superfan")
                    .font(.system(size: 30, weight: .black))
                    .foregroundStyle(.orange.gradient)
            }
        }

        ProgressView {
            Text("Loading...")
        }
    }
}

#Preview {
    SplashScreenView()
}
