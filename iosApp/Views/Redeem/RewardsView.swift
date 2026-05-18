//
//  RewardsView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/28/26.
//

import SwiftUI
import Shared

// this is really really nice actually i'm suprised swift didnt have it already
// if the index doesnt exist, it just returns nil rather than throwing an OOB error
extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

struct RewardsView: View {
    @State var items: [[Any]]
    var eventName: String? = nil
    
    @EnvironmentObject private var authManager: AuthManager
    //@EnvironmentObject public static var staticAuthManager: AuthManager // omg
    
    @State private var cart: [[Any]] = []
    @State private var showingCart = false
    @State private var showingEdit = false
    @State private var rewardId : String
    
    public static var currentId : String = ""
    
    // this is cool
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    private var cartTotal: Double {
        cart.compactMap { $0[safe: 1] as? Double }.reduce(0, +)
    }
    
    @State var output = "data"

    var body: some View {
        ZStack(alignment: .bottom) {
            // hidden nav link for admin edit
            NavigationLink(destination: RewardsEditingView(items: $items), isActive: $showingEdit) {
                EmptyView()
            }
            
            ScrollView {
                // remove these two please when they're not needed
//                Text(output)
//                Button("unprofessional test button try it") {
//                    output = "trying"
//                    
//                    RewardsView.currentId = rewardId
//                    
//                    // load the data
//                    Task { @MainActor in
//                        await loadDataFromServer(rewardListId: rewardId)
//                    }
//                }
                
                // event name subtitle, sits just below the large nav title
                if let eventName = eventName {
                    Text(eventName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 4)
                }
                
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, obj in
                        let name = obj[safe: 0] as? String
                        let cost = obj[safe: 1] as? Double
                        let url  = obj[safe: 2] as? String

                        var count = 0
                        let _ = cart.forEach { if ($0[safe: 0] as? String) == name { count += 1 } }

                        RewardItem(
                            name: name, cost: cost, url: url,
                            cartCount: count,
                            onAdd: { cart.append(obj) },
                            onRemove: {
                                if let idx = cart.lastIndex(where: { ($0[safe: 0] as? String) == name }) {
                                    cart.remove(at: idx)
                                }
                            }
                        )
                        .onTapGesture { cart.append(obj) }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, cart.isEmpty ? 16 : 110)
            }
            .onAppear {
                Task { @MainActor in
                    await loadDataFromServer(rewardListId: rewardId)
                }
            }
            .refreshable {
                Task { @MainActor in
                    await loadDataFromServer(rewardListId: rewardId)
                }
            } // shadows the parent NavigationView's pull to refresh

            // bottom cart bar, only visible when cart has items
            if !cart.isEmpty {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Int(cartTotal)) pts")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        Text("\(cart.count) item\(cart.count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button("Redeem") { showingCart = true }
                        .fontWeight(.semibold)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(.orange.gradient)
                                .shadow(color: .orange.opacity(0.3), radius: 6, x: 0, y: 3)
                        )
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(
                    Color(.secondarySystemGroupedBackground)
                        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: -4)
                )
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Rewards")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            // only admins see the edit button
            if authManager.user?.role == .admin {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingEdit = true }) {
                        Image(systemName: "pencil")
                    }
                }
            }
        }
        .sheet(isPresented: $showingCart) {
            RedeemCartView(
                cart: cart,
                onAdd: { name in
                    if let obj = items.first(where: { ($0[safe: 0] as? String) == name }) {
                        cart.append(obj)
                    }
                },
                onRemoveOne: { name in
                    if let idx = cart.lastIndex(where: { ($0[safe: 0] as? String) == name }) {
                        cart.remove(at: idx)
                    }
                },
                onConfirm: { cart.removeAll() }
            )
            .presentationDetents([.large])
        }
        .onAppear {
            RewardsView.currentId = rewardId
        }
    }

    // this is still called but is overriden very quickly, so i think its okay
    //static func withTestData(eventName: String? = nil, rewardId: String) -> RewardsView {
    static func withTestData(eventName: String? = nil, rewardId: String) -> RewardsView {
        var items: [[Any]] = [] // empty array nothing is loaded
        return RewardsView(items: items, eventName: eventName, rewardId: rewardId )
    }
    
    // load data
    func loadDataFromServer(rewardListId: String) async {
        // clear everything since it mightve already been loaded in once before
        items = []
        
        let url = URL(string: DebugView.ipStatic + "/rewards/\(rewardListId)")
        var request = URLRequest(url: url!)
        request.httpMethod = "GET"
        
        // we need an auth token to use the endpoint
        let userToken : String? = TokenProvider.shared.getToken()
        if (userToken == nil) {
            // sad
            output = "token is nil :("
            return;
        }
        
        request.setValue("Bearer \( userToken! )", forHTTPHeaderField: "Authorization")
        
        // request the data now
        do {
            var (requestData, _) = try await URLSession.shared.data(for: request)
            
            print(String(data: requestData, encoding: .utf8) ?? "string could not be made.")
            output = String(data: requestData, encoding: .utf8) ?? "string could not be made."
            
            // loop throuygh the datat to load the stuff ibto the ui
            // we arent using implicit json here because i dont think i added json array support
            
            // parse the outer Reward object first
            if let outerDict = try? JSONSerialization.jsonObject(with: requestData) as? NSDictionary {
                print(outerDict) // see what the server is actually returning
                
                // items is a JSON string inside the reward object, parse it too
                let itemsString = outerDict.value(forKey: "items") as? String ?? "[]"
                let itemsData = itemsString.data(using: .utf8) ?? Data()
                
                let array = try? JSONSerialization.jsonObject(with: itemsData) as? NSArray
                
                for item in array ?? [] {
                    let dict = item as! NSDictionary
                    let name = (dict.value(forKey: "name") as? String ?? "").fromBase64() ?? ""
                    let cost = dict.value(forKey: "cost") as? Double ?? Double(dict.value(forKey: "cost") as? Int ?? 0)
                    let imageURL = (dict.value(forKey: "imageURL") as? String ?? "").fromBase64() ?? ""
                    let stock = dict.value(forKey: "stock") as? Int ?? 0
                    
                    items.append(
                        [
                            [name, cost, imageURL]
                        ]
                    )
                }
            }
        
        } catch {
            output = error.localizedDescription
        }
    }
}

#Preview {
    NavigationView {
        RewardsView.withTestData(rewardId: "")
    }
}
