//
//  RedeemingView.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/28/26.
//

import SwiftUI

struct RedeemingView: View {
    @Environment(\.dismiss) var dismiss

    @State var offset = 0.0
    var itemName = ""

    var body: some View {
        VStack(spacing: 0) {
            // confirmation header
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.green)

                Text("Order Placed!")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Text("Show this QR code at the counter")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 32)
            .padding(.bottom, 28)

            // QR code card
            // TODO: actually do this based on all the data we know from the purchase.
            // ALSO should only show once the server has confirmed a redeeming order has been made.
            VStack(spacing: 14) {
                Image(uiImage: generateQRCode(from: createOrderID(offset: offset)))
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240, height: 240)
                    .padding(20)
                    .background(.white)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)

                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text("Expires in XX minutes") // TODO: actually do this
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            // cancel
            Button(action: {
                withAnimation(.easeInOut(duration: 0.5)) {
                    offset += 1000 // also shifts caesar cipher seed for next order
                }
                dismiss()
            }) {
                Text("Cancel Order")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.red.opacity(0.08))
                    )
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }

    // unused
    func createOrderID(offset: Double) -> String {
        // TODO BELOW (or do seavers good suggestion)
        // emulate the functionality until it actually is programmed in
        var uuid = ""
        for i in 1..<3 {
            uuid += caesarCipher(UUID().uuidString, shift: (i * 3 + Int(offset)))
        }

        var ret = uuid
        ret += Date.now.formatted(date: .long, time: .complete)

        return ret.data(using: .utf8)!.base64EncodedString()
    }

    // took this code from the internet since it's a temporary method for qr code placeholders
    // TODO: REMOVE AS ITS NOW UNUSED
    func caesarCipher(_ text: String, shift: Int) -> String {
        let alphabet = "abcdefghijklmnopqrstuvwxyz"
        let shiftValue = shift % 26 // keep within alphabet bounds

        return text.map { char -> String in
            guard let index = alphabet.firstIndex(of: Character(char.lowercased())) else {
                return String(char) // non-letter passthrough
            }

            let originalIndex = alphabet.distance(from: alphabet.startIndex, to: index)
            let newIndex = (originalIndex + shiftValue + 26) % 26 // handle negative shifts
            let newChar = alphabet[alphabet.index(alphabet.startIndex, offsetBy: newIndex)]

            return char.isUppercase ? newChar.uppercased() : String(newChar)
        }.joined()
    }
}

#Preview {
    RedeemingView()
}

