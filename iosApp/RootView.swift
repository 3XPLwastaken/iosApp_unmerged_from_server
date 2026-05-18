import SwiftUI
import Shared
import AlertToast


struct RootView: View {
    @EnvironmentObject private var authManager: AuthManager
    
    var body: some View {
        Group {
            if authManager.isAuthenticated && authManager.user != nil {
                AppView()
                    .transition(.slideWithOpacity)
            } else {
                AuthView()
                    .transition(.slideWithOpacity)
            }
        }
        .tint(.orange)
        .animation(.easeInOut(duration: 0.5), value: authManager.isAuthenticated)
    }
    
}



struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
            .environmentObject(AuthManager())
    }
}
