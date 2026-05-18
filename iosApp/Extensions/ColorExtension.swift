//
//  ColorExtensiom.swift
//  iosApp
//
//  Created by DANIEL ARGHAVANI BADRABAD on 4/27/26.
//

import SwiftUI

extension Color {
    func mix(with other: Color, by fraction: Double) -> Color {
        let fraction = max(0, min(1, fraction))
        let inverse = 1.0 - fraction

        let selfComponents = UIColor(self).cgColor.components ?? [0, 0, 0, 1]
        let otherComponents = UIColor(other).cgColor.components ?? [0, 0, 0, 1]

        // handle grayscale colors (2 components: white + alpha)
        let sr, sg, sb, sa: CGFloat
        let or_, og, ob, oa: CGFloat

        if selfComponents.count == 2 {
            sr = selfComponents[0]; sg = selfComponents[0]; sb = selfComponents[0]; sa = selfComponents[1]
        } else {
            sr = selfComponents[0]; sg = selfComponents[1]; sb = selfComponents[2]; sa = selfComponents[3]
        }

        if otherComponents.count == 2 {
            or_ = otherComponents[0]; og = otherComponents[0]; ob = otherComponents[0]; oa = otherComponents[1]
        } else {
            or_ = otherComponents[0]; og = otherComponents[1]; ob = otherComponents[2]; oa = otherComponents[3]
        }

        return Color(
            red:     Double(sr) * inverse + Double(or_) * fraction,
            green:   Double(sg) * inverse + Double(og) * fraction,
            blue:    Double(sb) * inverse + Double(ob) * fraction,
            opacity: Double(sa) * inverse + Double(oa) * fraction
        )
    }
}
