import Foundation

/// Garment color as a fixed value that does not depend on the app language.
/// Logic (the namer rules, and later match scoring) compares these cases;
/// `localizedName` is only for display and VoiceOver.
nonisolated enum GarmentColorName: String, Sendable, CaseIterable {
    // Neutrals
    case white, offWhite, lightGray, gray, darkGray, charcoal, black
    // Reds and pinks
    case red, lightRed, darkRed, burgundy, lightPink, pink, fuchsia
    // Oranges and yellows
    case coral, peach, orange, lightOrange, yellow, lightYellow, mustard
    // Beiges and browns
    case cream, beige, camel, lightBrown, brown, darkBrown
    // Greens
    case lightGreen, mint, green, darkGreen, olive, turquoise
    // Blues
    case blue, skyBlue, lightBlue, denimBlue, mediumBlue, royalBlue, darkBlue, navy
    // Purples
    case lilac, mauve, purple

    /// Shown when the color could not be measured. Separate key from the pattern's
    /// "Unclear", because Arabic uses a different form (masculine) for the color.
    static var unclearName: String {
        String(localized: "color.unclear", defaultValue: "Unclear",
               comment: "Shown as the color when it could not be recognized. Masculine in Arabic (refers to the color).")
    }

    /// Shown and spoken with the closest color when the color model was not sure.
    static var betterLightTip: String {
        String(localized: "Take the photo in better light.",
               comment: "Tip shown and spoken after the color when the app is not sure about it.")
    }

    /// The name to show, with "Probably" when the color model was not sure.
    func displayName(isSure: Bool) -> String {
        guard !isSure else { return localizedName }
        return String(localized: "Probably \(localizedName)",
                      comment: "Shown and spoken when the app is not sure about the color. The variable is the color name.")
    }

    /// The name in the app language, for display and VoiceOver only.
    var localizedName: String {
        switch self {
        case .white:       String(localized: "White", comment: "Color name.")
        case .offWhite:    String(localized: "Off-white", comment: "Color name.")
        case .lightGray:   String(localized: "Light gray", comment: "Color name.")
        case .gray:        String(localized: "Gray", comment: "Color name.")
        case .darkGray:    String(localized: "Dark gray", comment: "Color name.")
        case .charcoal:    String(localized: "Charcoal", comment: "Color name.")
        case .black:       String(localized: "Black", comment: "Color name.")
        case .red:         String(localized: "Red", comment: "Color name.")
        case .lightRed:    String(localized: "Light red", comment: "Color name.")
        case .darkRed:     String(localized: "Dark red", comment: "Color name.")
        case .burgundy:    String(localized: "Burgundy", comment: "Color name.")
        case .lightPink:   String(localized: "Light pink", comment: "Color name.")
        case .pink:        String(localized: "Pink", comment: "Color name.")
        case .fuchsia:     String(localized: "Fuchsia", comment: "Color name.")
        case .coral:       String(localized: "Coral", comment: "Color name.")
        case .peach:       String(localized: "Peach", comment: "Color name.")
        case .orange:      String(localized: "Orange", comment: "Color name.")
        case .lightOrange: String(localized: "Light orange", comment: "Color name.")
        case .yellow:      String(localized: "Yellow", comment: "Color name.")
        case .lightYellow: String(localized: "Light yellow", comment: "Color name.")
        case .mustard:     String(localized: "Mustard", comment: "Color name.")
        case .cream:       String(localized: "Cream", comment: "Color name.")
        case .beige:       String(localized: "Beige", comment: "Color name.")
        case .camel:       String(localized: "Camel", comment: "Color name.")
        case .lightBrown:  String(localized: "Light brown", comment: "Color name.")
        case .brown:       String(localized: "Brown", comment: "Color name.")
        case .darkBrown:   String(localized: "Dark brown", comment: "Color name.")
        case .lightGreen:  String(localized: "Light green", comment: "Color name.")
        case .mint:        String(localized: "Mint", comment: "Color name.")
        case .green:       String(localized: "Green", comment: "Color name.")
        case .darkGreen:   String(localized: "Dark green", comment: "Color name.")
        case .olive:       String(localized: "Olive", comment: "Color name.")
        case .turquoise:   String(localized: "Turquoise", comment: "Color name.")
        case .blue:        String(localized: "Blue", comment: "Color name.")
        case .skyBlue:     String(localized: "Sky blue", comment: "Color name.")
        case .lightBlue:   String(localized: "Light blue", comment: "Color name.")
        case .denimBlue:   String(localized: "Denim blue", comment: "Color name.")
        case .mediumBlue:  String(localized: "Medium blue", comment: "Color name.")
        case .royalBlue:   String(localized: "Royal blue", comment: "Color name.")
        case .darkBlue:    String(localized: "Dark blue", comment: "Color name.")
        case .navy:        String(localized: "Navy", comment: "Color name.")
        case .lilac:       String(localized: "Lilac", comment: "Color name.")
        case .mauve:       String(localized: "Mauve", comment: "Color name.")
        case .purple:      String(localized: "Purple", comment: "Color name.")
        }
    }
}
