//
//  RewardsEditingView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/30/26.
//


import SwiftUI
import Shared

// todo: move this to its own file
extension String {
    func toBase64() -> String {
        return self.data(using: .utf8)!.base64EncodedString()
    }
    
    func fromBase64() -> String {
        var base64 : String
        
        do {
            base64 = String(data: (Data(base64Encoded: self) ?? "".data(using: .utf8)!), encoding: .utf8)!
        } catch {
            // the warning is a lie ^^
            base64 = "failed to decode from base64"
        }
        
        return base64
    }
}

// model used only for the editing menus
struct RewardEditingModel: Identifiable {
    var id = UUID()
    var name: String
    var cost: Double
    var imageURL: String
    var stock: Int
    
    
    // i didnt wanna make this an extension because it isnt useful enough to end up as one yet
    func containsInvalidCharacters(str: String) -> Bool {
        for chr in str {
            if !chr.isLetter && !chr.isNumber && !(chr == " ") {
                print("badchr: \(chr)")
                return true
            }
        }
        
        return false
    }
    
    
    // to json
    // we convert the data to base64 so that way we dont have to worry about any of the data breaking our formatting
    func toJson() -> String? {
        if (containsInvalidCharacters(str: name)) {
            return "{\(containsInvalidCharacters(str: name)), \(name)}"//nil
        }
        
        return """
{
    \"name\" : \"\(name.toBase64())\",
    \"cost\" : \(cost),
    \"imageURL\" : \"\(imageURL.toBase64())\",
    \"stock\" : \(stock)
}
""".replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\t", with: "")
            .replacingOccurrences(of: "    ", with: "")
    }
}



struct RewardsEditingView: View {
    @Binding var items: [[Any]]

    @State private var entries: [RewardEditingModel] = []
    @State private var showingAddItem = false
    @State private var showingDeleteAlert = false
    @State private var entryToDelete: RewardEditingModel? = nil

    var body: some View {
        List {
            ForEach($entries) { $entry in
                NavigationLink(destination: RewardItemEditView(
                    entry: $entry,
                    onDelete: {
                        entries.removeAll { $0.id == entry.id }
                        syncWithServer()
                    },
                    onSave: {
                        syncWithServer()
                    }
                )) {
                    RewardEditRow(entry: entry)
                }
            }
            
            .onDelete { indexSet in
                entries.remove(atOffsets: indexSet)
                syncWithServer()
            }
        }
        .listStyle(.insetGrouped)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Edit Rewards")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddItem = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .onAppear {
            if entries.isEmpty {
                entries = []
                for item in items {
                    let name = (item.count > 0 ? item[0] as? String ?? "" : "")//.fromBase64()
                    let cost = item.count > 1 ? (item[1] as? Double ?? Double(item[1] as? Int ?? 0)) : 0.0
                    let imageURL = (item.count > 2 ? item[2] as? String ?? "" : "")//.fromBase64()
                    let stock = item.count > 3 ? (item[3] as? Int ?? 0) : 0
                    entries.append(RewardEditingModel(name: name, cost: cost, imageURL: imageURL, stock: stock))
                }
            }
        }
        .sheet(isPresented: $showingAddItem) {
            NavigationView {
                RewardItemEditView(
                    entry: .constant(RewardEditingModel(name: "", cost: 0, imageURL: "", stock: 0)),
                    isNew: true,
                    onDelete: { },
                    onSave: { },
                    onAdd: { newEntry in
                        entries.append(newEntry)
                        syncWithServer()
                    }
                )
            }
        }
    }

    //TODO: make this use the kotlin shared files like how brennan designed this repo
    
    // saves to server
    private func syncWithServer() {
        Task {
            // build the items json array
            var itemsArray = "["
            
            for item in entries {
                itemsArray += (item.toJson() ?? "{}") + ","
            }
            
            itemsArray = String(itemsArray.dropLast())
            itemsArray += "]"

            // build data to send to server using JSONSerialization so my life is easier
            let postData: [String: String] = [
                "rewardEventId": RewardsView.currentId,
                "rewardJson": itemsArray
            ]

            let httpBody = try? JSONSerialization.data(withJSONObject: postData)

            // post to server
            let url = URL(string: DebugView.ipStatic + "/rewards/set/\(RewardsView.currentId)")
            var request = URLRequest(url: url!)
            
            request.httpMethod = "POST"
            request.httpBody = httpBody

            // we need an auth token to use the endpoint
            let userToken: String? = TokenProvider.shared.getToken()
            if userToken == nil {
                // sad
                return
            }

            // set auth
            request.setValue("Bearer \(userToken!)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            // request the data now
            do {
                let (data, _) = try await URLSession.shared.data(for: request)
                print(String(data: data, encoding: .utf8) ?? "string could not be made.")
            } catch {
                print(error.localizedDescription)
            }
        }
    }
}

struct RewardEditRow: View {
    let entry: RewardEditingModel

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: entry.imageURL)) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "gift")
                    .foregroundColor(.secondary)
            }
            .frame(width: 40, height: 40)
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name.isEmpty ? "Unnamed Item" : entry.name)
                    .font(.headline)
                    .foregroundColor(entry.name.isEmpty ? .secondary : .primary)
                HStack(spacing: 8) {
                    Text("\(Int(entry.cost)) pts")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text("·")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(entry.stock) in stock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
