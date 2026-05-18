//
//  RewardItemEditView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/30/26.
//

import SwiftUI

struct RewardItemEditView: View {
    @Binding var entry: RewardEditingModel

    // functions that are defined in the creation of this view
    var isNew: Bool = false
    var onDelete: () -> Void
    var onSave: () -> Void
    var onAdd: ((RewardEditingModel) -> Void)? = nil // only used when isNew = true

    @Environment(\.dismiss) private var dismiss

    // local version so edits only commit on save
    @State private var draftName: String = ""
    @State private var draftCost: Double = 0
    @State private var draftCostText: String = ""
    @State private var draftImageURL: String = ""
    @State private var draftStock: Int = 0
    
    @State private var showingDeleteAlert = false

    private var hasChanges: Bool {
        draftName != entry.name ||
        draftCost != entry.cost ||
        draftImageURL != entry.imageURL ||
        draftStock != entry.stock
    }

    var body: some View {
        Form {
            Section("Item Details") {
                LabeledContent("Name") {
                    TextField("e.g. Free Coffee", text: $draftName)
                        .multilineTextAlignment(.trailing)
                }

                LabeledContent("Price (pts)") {
                    TextField("0", text: $draftCostText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: draftCostText) { val in
                            draftCost = Double(val) ?? draftCost
                        }
                }

                Stepper("Stock: \(draftStock)", value: $draftStock, in: 0...9999)
            }

            Section("Image") {
                LabeledContent("URL") {
                    TextField("https://...", text: $draftImageURL)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }

                if !draftImageURL.isEmpty {
                    HStack {
                        Spacer()
                        AsyncImage(url: URL(string: draftImageURL)) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(width: 80, height: 80)
                        .cornerRadius(10)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
            }

            if !isNew {
                Section {
                    Button(role: .destructive, action: { showingDeleteAlert = true }) {
                        HStack {
                            Spacer()
                            Text("Delete Item")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }
            }
        }
        
        .navigationTitle(isNew ? "New Item" : "Edit Item") // my beloved
        .navigationBarTitleDisplayMode(.inline)
        
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Save") {
                    saveItems()
                    dismiss()
                }
                .fontWeight(.semibold)
                .disabled(draftName.isEmpty)
            }
        }
        
        .onAppear {
            draftName = entry.name
            draftCost = Double(entry.cost)
            draftCostText = entry.cost == 0 ? "" : String(entry.cost)
            draftImageURL = entry.imageURL
            draftStock = entry.stock
        }
        
        .alert("Delete Item", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            
            Button("Delete", role: .destructive) {
                onDelete()
                dismiss()
            }
        }
        message: {
            Text("Are you sure you want to remove \"\(entry.name)\"?")
        }
    }

    private func saveItems() {
        if isNew {
            let newEntry = RewardEditingModel(
                name: draftName,
                cost: draftCost,
                imageURL: draftImageURL,
                stock: draftStock
            )
            
            onAdd?(newEntry)
            return
        }
        
        entry.name = draftName
        entry.cost = draftCost
        entry.imageURL = draftImageURL
        entry.stock = draftStock
        
        onSave()
    }
}
