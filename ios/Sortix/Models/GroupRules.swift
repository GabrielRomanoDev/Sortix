/// The optional rules of a group (BR-02).
struct GroupRules: Equatable, Sendable {
    /// Added in 1.1, so groups created before it never have one.
    var minGiftValue: Money?
    var maxGiftValue: Money?
    var eventDate: CalendarDate?
    var location: String?
    var notes: String?
}
