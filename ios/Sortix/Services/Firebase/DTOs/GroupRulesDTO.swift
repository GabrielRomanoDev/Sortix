/// The `rules` map, written on the group and copied to every link document (section 11.2).
/// Rules that were not filled in are left out.
///
/// `minGiftValue` arrived in 1.1. Groups from 1.0 do not have it, and the 1.0 app ignores it when
/// reading a newer group.
struct GroupRulesDTO: Codable, Equatable {
    let minGiftValue: MoneyDTO?
    let maxGiftValue: MoneyDTO?
    /// `YYYY-MM-DD`.
    let eventDate: String?
    let location: String?
    let notes: String?

    init(_ rules: GroupRules) {
        minGiftValue = rules.minGiftValue.map(MoneyDTO.init)
        maxGiftValue = rules.maxGiftValue.map(MoneyDTO.init)
        eventDate = rules.eventDate?.isoString
        location = rules.location
        notes = rules.notes
    }

    /// The rules as the app uses them. A date in an unexpected format is dropped.
    var rules: GroupRules {
        GroupRules(
            minGiftValue: minGiftValue?.money,
            maxGiftValue: maxGiftValue?.money,
            eventDate: eventDate.flatMap(CalendarDate.init(isoString:)),
            location: location,
            notes: notes
        )
    }
}
