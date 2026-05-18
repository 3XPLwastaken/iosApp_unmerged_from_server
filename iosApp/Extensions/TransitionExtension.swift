//
//  TransitionExtension.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/9/25.
//

import SwiftUI
import Foundation

// defines app-wide transitions
extension AnyTransition {
    public static var slideWithOpacity: AnyTransition {
        return .asymmetric(
            insertion: .move(edge: .leading).combined(with: .opacity),
            removal: .move(edge: .trailing).combined(with: .opacity)
        )
    }
}
