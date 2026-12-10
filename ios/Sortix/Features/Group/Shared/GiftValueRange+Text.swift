import Foundation

extension GiftValueRange {
    /// Such as "Até: R$ 200,00", "Mínimo: R$ 100,00" or "Entre: R$ 100,00 e R$ 200,00". Screens show
    /// it after the gift value symbol (`IconToken.giftValue`).
    var text: String {
        switch self {
        case .upTo(let maxValue): String(localized: .giftValueMaximum(maxValue))
        case .from(let minValue): String(localized: .giftValueMinimum(minValue))
        case .between(let minValue, let maxValue): String(localized: .giftValueBetween(minValue, maxValue))
        case .exactly(let value): String(localized: .giftValueExact(value))
        }
    }
}
