//
//  SwiftUIView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 5/7/26.
//

import SwiftUI
import Shared

struct DebugView: View {
    @State var ip : String = UserDefaults.standard.string(forKey: "serverIP") ?? "default"
    static var ipStatic : String = UserDefaults.standard.string(forKey: "serverIP") ?? "default"
    @State var changed : Bool = false
    
    @State var showCustomIp = false
    @State var willGetLoggedOut : Bool = false
    
    // servers
    @State var testServers : [[String]] = [
        ["Default", "~"], // default (brennans server)
        
        [
            "Rewards Test", "http://superfan.arghavani.monster/"
        ]
    ]

    var body: some View {
        VStack {
            if !showCustomIp {
                Spacer().frame(height: 30)
                
                Text("Select a beta test below to enable testing features.")
                    .foregroundStyle(.gray)
                    .font(.headline)
                    .bold()
                
                List {
                    ForEach(testServers, id: \.self) { entry in
                        Button(action: {
                            ip = entry[1]
                            ip = DebugView.changeIP(ip: ip)
                            
                            changed = true
                            willGetLoggedOut = true
                        }) {
                            HStack {
                                // is ip or is default
                                if ip == entry[1] || entry[0] == "Default" && entry[1] == "" {
                                    Image(systemName: "checkmark.app")
                                        .resizable()
                                        .frame(
                                            width: 28,
                                            height: 28
                                        )
                                        .foregroundStyle(.blue)
                                }
                                
                                Text(entry[0])
        //                        Text(DebugView.isRunningInTestEnviornment())
                            }
                        }
                        .scaledToFill()
                        .sensoryFeedback(.impact, trigger: changed)
                    }
                }
                
                Button("Custom IP") {
                    showCustomIp = true
                }
            } else {
                Text("put the custom server ip below")
                TextField(text: $ip) {
                    
                }
                
                if changed {
                    Text("changed server ip!!!")
                }
                
                Button("apply") {
                    ip = DebugView.changeIP(ip: ip)
                    changed = true
                }
                
                Button("go back") {
                    showCustomIp = false
                }
            }
        }.alert("Switching to this test will log you out of your account.", isPresented: $willGetLoggedOut) {
            Button("Switch") {
                
            }
            
            Button("Don't Switch") {
                
            }
        }
    }
    
    // top 10 code ever
    static func changeIP(ip: String) -> String {
        var usedIp = ip
        if usedIp == "~" { // use the saved default
            usedIp = UserDefaults.standard.string(forKey: "serverIP") ?? "default" //ipStatic
        }
        
        if usedIp == "default" {
            usedIp = ""
        }
        
        SharedClientProvider.shared.changeIP(ip: usedIp)
        UserDefaults.standard.set(usedIp, forKey: "serverIP")
        ipStatic = usedIp
        
        return ip
    }
    
    // TODO: move this somewhere else?
    static func isRunningInTestEnviornment() -> Bool {
        // is running in iphone simulator
        #if targetEnvironment(simulator)
            return true
        #else
        #endif
        
        // is running in iphone ui preview
        do {
            if ProcessInfo().environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
                return true
            }
        } catch {}
        
        // is enrolled with testflight
        guard let path = Bundle.main.appStoreReceiptURL?.path else {
            return false
        }
        return path.contains("sandboxReceipt") && !path.contains("CoreSimulator")
    }
}

#Preview {
    DebugView()
}
