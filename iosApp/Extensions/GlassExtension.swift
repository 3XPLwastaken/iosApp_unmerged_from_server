//
//  GlassExtension.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/27/26.
//

import SwiftUI

extension View {
    @ViewBuilder
    func glassIfAvailable(cornerRadius: CGFloat = 16) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
        } else {
            self
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
    }
    
    
    @ViewBuilder
    func glassIfAvailable(cornerRadius: CGFloat = 16, tint: Color) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive().tint(tint), in: .rect(cornerRadius: cornerRadius))
        } else {
            self
                .background(.ultraThinMaterial)
                .tint(tint)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
    }
}
