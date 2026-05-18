//
//  AppDelegate.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/14/25.
//

import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        print(url)
        return true
    }
}
