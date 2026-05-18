import SwiftUI

@main
struct iOSApp: App {
    @StateObject var authManager = AuthManager()
    @StateObject var locationManager = LocationManager()
    @StateObject var redemptionManager = RedemptionManager()
    @StateObject var notificationManager = EventNotificationManager()

    @State var params = [String: String]()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear {
                    var _ = DebugView.changeIP(ip: "~") // tells the code to just set the ip saved in userdefaults
                }
                .onOpenURL { url in
                    debugPrint("app opened from url: \(url)")
                    if let urlParams = url.queryParameters {
                        debugPrint("url params: \(urlParams)")
                        params = urlParams
                        redemptionManager.isPresentingRedemptionSheet = true
                    }
                }
                .sheet(isPresented: $redemptionManager.isPresentingRedemptionSheet) {
                    RedemptionView(eventId: params["event_id"] ?? "", code: params["code"] ?? "")
                        .presentationDetents([.medium])
                }
        }
        
        
        .environmentObject(authManager)
        .environmentObject(locationManager)
        .environmentObject(redemptionManager)
        .environmentObject(notificationManager)
    }
}
