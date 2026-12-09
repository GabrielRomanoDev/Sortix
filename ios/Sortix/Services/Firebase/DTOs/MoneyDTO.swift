/// `rules.minGiftValue` and `rules.maxGiftValue` in Firestore (section 11.2).
struct MoneyDTO: Codable, Equatable {
    let amountMinor: Int
    let currencyCode: String

    init(_ money: Money) {
        amountMinor = money.amountMinor
        currencyCode = money.currencyCode
    }

    var money: Money {
        Money(amountMinor: amountMinor, currencyCode: currencyCode)
    }
}
