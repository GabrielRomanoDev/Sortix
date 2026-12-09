import Foundation

/// The group's gift value as participants see it, with the amounts already formatted with the
/// screen's locale (BR-02). The ViewController turns it into text through `text`.
enum GiftValueRange: Equatable {
    case upTo(String)
    case from(String)
    case between(min: String, max: String)
    /// The minimum and the maximum are the same amount.
    case exactly(String)

    /// `nil` when the group has neither a minimum nor a maximum.
    init?(rules: GroupRules, locale: Locale) {
        switch (rules.minGiftValue, rules.maxGiftValue) {
        case let (minValue?, maxValue?) where minValue == maxValue:
            self = .exactly(minValue.formatted(locale: locale))
        case let (minValue?, maxValue?):
            self = .between(min: minValue.formatted(locale: locale), max: maxValue.formatted(locale: locale))
        case let (minValue?, nil):
            self = .from(minValue.formatted(locale: locale))
        case let (nil, maxValue?):
            self = .upTo(maxValue.formatted(locale: locale))
        case (nil, nil):
            return nil
        }
    }
}
