import Foundation

extension GiftValueRange {
    /// A phrase meant to go inside a sentence, such as "até R$ 100,00" or "de R$ 50,00 a R$ 100,00".
    var text: String {
        switch self {
        case .upTo(let maxValue): String(localized: .giftValueUpTo(maxValue))
        case .from(let minValue): String(localized: .giftValueFrom(minValue))
        case .between(let minValue, let maxValue): String(localized: .giftValueBetween(minValue, maxValue))
        case .exactly(let value): value
        }
    }
}
