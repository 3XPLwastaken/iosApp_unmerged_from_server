//
//  ToastConfig.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/9/25.
//

import Foundation
import AlertToast

struct ToastConfig {
    let type: AlertToast.AlertType
    let title: String
    let subtitle: String?
    
    static func error(_ title: String, subtitle: String? = nil) -> ToastConfig {
        ToastConfig(type: .error(.red), title: title, subtitle: subtitle)
    }
    
    static func success(_ title: String, subtitle: String? = nil) -> ToastConfig {
        ToastConfig(type: .complete(.green), title: title, subtitle: subtitle)
    }
    
    static func loading(_ title: String) -> ToastConfig {
        ToastConfig(type: .loading, title: title, subtitle: nil)
    }
}
