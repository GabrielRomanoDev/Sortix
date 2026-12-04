/// What a content report about a suggestion carries (BR-62). It names the group by its ID, never by
/// a token, so the email does not open anyone's draw.
struct WishReport: Equatable, Sendable {
    let groupID: GroupID
    let memberName: String
    let wishDescription: String
}
