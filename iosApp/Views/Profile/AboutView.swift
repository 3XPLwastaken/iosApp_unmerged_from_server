//
//  AboutView.swift
//  iosApp
//
//  Created by Brennan Reinhard on 3/21/26.
//

import SwiftUI

struct AboutView: View {
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    @Environment(\.colorScheme) var colorScheme

    let libraries: [(name: String, author: String, url: String, license: String)] = [
        ("AlertToast", "Elai Zuberman", "https://github.com/elai950/AlertToast", "MIT License"),
        ("CodeScanner", "Paul Hudson", "https://github.com/twostraws/CodeScanner", "MIT License"),
        ("HorizonCalendar", "Airbnb", "https://github.com/airbnb/HorizonCalendar", "Apache 2.0 License"),
        ("KeychainSwift", "Evgenii Neumerzhitckii", "https://github.com/evgenyneu/keychain-swift", "MIT License"),
    ]

    var body: some View {
        VStack {
            ScrollView {
                Image(colorScheme == .dark ? "logo_light" : "logo_dark")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 200)
                    .padding()
                    .shadow(color: colorScheme == .dark ? .white : .black, radius: 7)
                Text("CLC Superfan")
                    .bold()
                Text("Version \(appVersion ?? "Unknown")")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading) {
                    Text("Authors:")
                        .bold()
                    Text("Brennan Reinhard")
                    Text("Keshav Parikh")

                    Text("Libraries Used:")
                        .bold()
                        .padding(.top, 5)
                    ForEach(libraries, id: \.url) { library in
                        HStack {
                            VStack(alignment: .leading) {
                                Link(library.name, destination: URL(string: library.url)!)
                                    .bold()
                                Text(library.author)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(library.license)
                        }
                        .padding(.top, 5)
                    }
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(.systemGray6))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            Text("©2026 Crystal Lake Central High School")
        }
        .navigationTitle("About")
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
