import Foundation

extension GiftValueRange {
    /// Such as "Até: R$ 200,00", "A partir de: R$ 100,00" or "Entre: R$ 100,00 e R$ 200,00". Screens
    /// show it after the gift value symbol (`IconToken.giftValue`).
    var text: String {
        switch self {
        case .upTo(let maxValue): String(localized: .giftValueMaximum(maxValue))
        case .from(let minValue): String(localized: .giftValueMinimum(minValue))
        case .between(let minValue, let maxValue): String(localized: .giftValueBetween(minValue, maxValue))
        case .exactly(let value): String(localized: .giftValueExact(value))
        }
    }

    /// For use inside a sentence, such as "até R$ 200,00", "a partir de R$ 100,00",
    /// "entre R$ 100,00 e R$ 200,00" or just "R$ 80,00".
    var inlineText: String {
        switch self {
        case .upTo(let maxValue): String(localized: .giftValueInlineMaximum(maxValue))
        case .from(let minValue): String(localized: .giftValueInlineMinimum(minValue))
        case .between(let minValue, let maxValue): String(localized: .giftValueInlineBetween(minValue, maxValue))
        case .exactly(let value): value
        }
    }
}
