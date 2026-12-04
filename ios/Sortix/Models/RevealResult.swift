/// What the reveal shows: who the person drew, the group rules and that person's suggestions
/// (section 13.3.3).
///
/// It is the draw result: never log it or store it on the device (P3, BR-55).
struct RevealResult: Equatable, Sendable {
    let receiverName: String
    let rules: GroupRules
    /// Sorted by creation, oldest first.
    let wishes: [Wish]
}
