//
//  HarmonyPreview.swift
//  Be the Impact
//
//  Created by Raghad Alqahtani on 15/07/1448 AH.
//

import Foundation
import SwiftUI

struct HarmonyPreview: View {
    var body: some View {
        let a = LabColor(hex: "#3A5BC7")!
        let b = LabColor(hex: "#111111")!
        Text(Match(score: harmonyScore(a, b)).title)
    }
}

#Preview { HarmonyPreview() }
