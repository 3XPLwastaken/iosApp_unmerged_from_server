//
//  QRGenerator.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/28/26.
//

// taken from stackoverflow somewhere

import SwiftUI
import CoreImage.CIFilterBuiltins

func generateQRCode(from string: String) -> UIImage {
    let context = CIContext()
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data(string.utf8)
    // optional: "L", "M", "Q", "H" — higher = more error correction
    filter.correctionLevel = "M"

    guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
          let cgImage = context.createCGImage(output, from: output.extent)
    else {
        return UIImage(systemName: "xmark.circle") ?? UIImage()
    }
    return UIImage(cgImage: cgImage)
}
