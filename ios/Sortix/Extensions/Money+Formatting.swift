import Foundation

extension Money {
    /// The amount as currency in the given locale, such as "R$ 100,00".
    func formatted(locale: Locale) -> String {
        amount.formatted(.currency(code: currencyCode).locale(locale))
    }
}
