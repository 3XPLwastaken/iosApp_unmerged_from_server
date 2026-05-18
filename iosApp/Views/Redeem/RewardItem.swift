//
//  RewardItem.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/27/26.
//

import SwiftUI

struct RewardItem: View {
    var name: String?
    var cost: Double?
    var url: String?
    var cartCount: Int = 0
    
    var onAdd: () -> Void = {}
    var onRemove: () -> Void = {}

    var body: some View {
        VStack(alignment: .center, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: url ?? "")) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Image(systemName: "gift")
                        .font(.title3)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.tertiarySystemGroupedBackground))
                }
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                if cartCount > 0 {
                    Text("\(cartCount)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(.orange.gradient)
                        .clipShape(Capsule())
                        .offset(x: 4, y: -4)
                }
            }

            Text(name ?? "Item")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            
            // this is actually always gonna be here but i mean lets be safe
            if let cost = cost {
                if cost == 0 {
                    Text("FREE!!!")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                } else {
                    Text("\(Int(cost)) pts")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .frame(height: 130)
        .glassIfAvailable()
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    cartCount > 0 ? Color.orange.opacity(0.5) : Color.clear,
                    lineWidth: 1.5
                )
        )
    }
}
