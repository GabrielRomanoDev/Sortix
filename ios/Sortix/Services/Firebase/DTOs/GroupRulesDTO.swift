/// The `rules` map, written on the group and copied to every link document (section 11.2).
/// Rules that were not filled in are left out.
struct GroupRulesDTO: Codable, Equatable {
    let maxGiftValue: MoneyDTO?
    /// `YYYY-MM-DD`.
    let eventDate: String?
    let location: String?
    let notes: String?

    init(_ rules: GroupRules) {
        maxGiftValue = rules.maxGiftValue.map(MoneyDTO.init)
        eventDate = rules.eventDate?.isoString
        location = rules.location
        notes = rules.notes
    }

    /// The rules as the app uses them. A date in an unexpected format is dropped.
    var rules: GroupRules {
        GroupRules(
            maxGiftValue: maxGiftValue?.money,
            eventDate: eventDate.flatMap(CalendarDate.init(isoString:)),
            location: location,
            notes: notes
        )
    }
}
