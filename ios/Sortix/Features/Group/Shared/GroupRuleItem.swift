import Foundation

/// A filled-in group rule, formatted for display. The ViewController picks the label from the kind.
struct GroupRuleItem: Equatable {
    enum Kind: Equatable {
        case minGiftValue
        case maxGiftValue
        case eventDate
        case location
    }

    let kind: Kind
    /// Already formatted with the screen's locale, such as "R$ 100,00" or "24/12/2026".
    let value: String

    /// The filled-in rules in display order. Notes are shown apart, as a paragraph.
    static func items(for rules: GroupRules, locale: Locale, calendar: Calendar) -> [GroupRuleItem] {
        var items: [GroupRuleItem] = []
        if let value = rules.minGiftValue {
            items.append(GroupRuleItem(kind: .minGiftValue, value: value.formatted(locale: locale)))
        }
        if let value = rules.maxGiftValue {
            items.append(GroupRuleItem(kind: .maxGiftValue, value: value.formatted(locale: locale)))
        }
        if let date = rules.eventDate?.date(in: calendar) {
            let style = Date.FormatStyle(date: .numeric, time: .omitted, locale: locale, calendar: calendar,
                                         timeZone: calendar.timeZone)
            items.append(GroupRuleItem(kind: .eventDate, value: date.formatted(style)))
        }
        if let location = rules.location {
            items.append(GroupRuleItem(kind: .location, value: location))
        }
        return items
    }
}
