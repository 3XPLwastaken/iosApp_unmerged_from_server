//
//  RedeemCartView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/28/26.
//

import SwiftUI
import AlertToast
import Shared

// TODO: move this to its own file
struct CartLine: Identifiable {
    let id: String
    let name: String
    let unitCost: Double
    let url: String?
    var quantity: Int
}


struct RedeemCartView: View {
    let cart: [[Any]]
    var onAdd: (String) -> Void
    var onRemoveOne: (String) -> Void
    var onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    
    @EnvironmentObject private var authManager: AuthManager
    
    @State private var hasConfirmed = false
    @State private var successTrigger = false
    @State private var showingConfirmAlert = false
    
    // USED IN REDEEMCREATION!
    var eventName : String?
    var eventDate : Date?

    var body: some View {
        // group cart items by name
        var lines: [CartLine] = []
        
        for obj in cart {
            let name = obj[safe: 0] as? String ?? "Item"
            let cost = obj[safe: 1] as? Double ?? 0
            let url  = obj[safe: 2] as? String

            // if it exists already in the array just increase the quanitity
            if let i = lines.firstIndex(where: { $0.name == name }) {
                lines[i].quantity += 1
            } else {
                lines.append(CartLine(id: name, name: name, unitCost: cost, url: url, quantity: 1))
            }
        }

        // totals
        var total = 0
        var itemCount = 0
        for l in lines {
            total += Int(l.unitCost) * l.quantity
            itemCount += l.quantity
        }

        return NavigationView {
            VStack(spacing: 0) {
                if hasConfirmed {
                    VStack(spacing: 0) {
                        Text("Please show to a person at a concession stand to allow them to complete your order")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()

                        // same thing as the cart but this one is view only and cant be altered
                        List {
                            ForEach(lines) { line in
                                HStack(spacing: 12) {
                                    AsyncImage(url: URL(string: line.url ?? ""))
                                        .frame(width: 50, height: 50)
                                        .background(Color.gray.opacity(0.15))
                                        .cornerRadius(6)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(line.name)
                                            .font(.body).bold()
                                        Text("\(Int(line.unitCost)) pts")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    Text("x\(line.quantity)")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .listStyle(.plain)

                        Divider()

                        VStack(spacing: 12) {
                            HStack {
                                Text("\(itemCount) item\(itemCount == 1 ? "" : "s")")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(total) pts")
                                    .font(.title3.bold())
                            }

                            Button {
                                onConfirm()
                                dismiss()
                                
                                // run this as a task because i dont want people to be stuck waiting on the menu
                                // for it to complete the purchase, technically this means im lying to them because it is very
                                // reversible until they click the "mark as completed button", but i think it's better this way
                                deductPoints(amount: total)
                            } label: {
                                Text("Mark as Completed")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.green)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding()
                    }
                } else if lines.isEmpty {
                    Text("cart's empty")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // cart edittable
                    List {
                        ForEach(lines) { line in
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: line.url ?? ""))
                                    .frame(width: 50, height: 50)
                                    .background(Color.gray.opacity(0.15))
                                    .cornerRadius(6)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(line.name)
                                        .font(.body).bold()
                                    Text("\(Int(line.unitCost)) pts")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 8) {
                                    Button {
                                        onRemoveOne(line.name)
                                    } label: {
                                        Image(systemName: line.quantity == 1 ? "xmark" : "minus")
                                            .foregroundColor(line.quantity == 1 ? .red : .orange)
                                            .frame(width: 28, height: 28)
                                    }
                                    .buttonStyle(.plain)

                                    Text("\(line.quantity)")
                                        .frame(minWidth: 20)

                                    Button {
                                        onAdd(line.name)
                                    } label: {
                                        Image(systemName: "plus")
                                            .foregroundColor(.orange)
                                            .frame(width: 28, height: 28)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(itemCount) item\(itemCount == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(total) pts")
                                .font(.title3.bold())
                                .foregroundColor(total > (authManager.user?.points ?? 0) ? .red : .primary)
                        }
                        Spacer()
                        Button {
                            showingConfirmAlert = true
                        } label: {
                            Text("Redeem")
                                .fontWeight(.semibold)
                                .foregroundColor(total > (authManager.user?.points ?? 0) ? Color(.secondaryLabel) : .white)
                                .padding(.horizontal, 28)
                                .padding(.vertical, 12)
                                .background(total > (authManager.user?.points ?? 0) ? Color(.systemFill) : Color.orange)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        .disabled(total > (authManager.user?.points ?? 0))
                    }
                    .padding()
                }
            }
            .navigationTitle(hasConfirmed ? "Your Order" : "Cart")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !hasConfirmed {
                        Button("Close") { dismiss() }
                    }
                }
            }
            .alert("Confirm Redemption", isPresented: $showingConfirmAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Redeem", role: .destructive) {
                    successTrigger.toggle()
                    hasConfirmed = true
                }
            } message: {
                Text("You will be charged \(total) points. This transaction cannot be cancelled.")
            }
        }
        .sensoryFeedback(.success, trigger: successTrigger)
    }
    
    // TODO: make this actually much more secure on the server by sending my list of items to make sure it matches
    // the items im trying to buy.
    
    public func deductPoints(amount: Int) {
        Task {
            let userToken = TokenProvider.shared.getToken()
            if userToken == nil { return }
            
            let userId = authManager.user?.id ?? ""
            if userId.isEmpty { return }
            
            let url = URL(string: DebugView.ipStatic + "/users/\(userId)/deductPoints")
            
            var request = URLRequest(url: url!)
            request.httpMethod = "POST"
            
            request.setValue("Bearer \(userToken!)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            let requestData = ["points": amount]
            request.httpBody = try? JSONSerialization.data(withJSONObject: requestData)
            
            AuthManager.optimisticPointOffset = amount
            Task {
                await authManager.refreshUser()
            }
            
            do {
                let (_, _) = try await URLSession.shared.data(for: request)
                
                // refresh user so points display updates
                AuthManager.optimisticPointOffset = 0
                await authManager.refreshUser()
            } catch {
                print(error.localizedDescription)
                
                // something went wrong with deducting the points, deduct them optimistically.
            }
        }
    }
}
