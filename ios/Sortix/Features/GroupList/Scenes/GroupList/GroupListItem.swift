/// One group in the list, ready to display. Tokens stay in the ViewModel.
struct GroupListItem: Equatable {
    let groupID: GroupID
    let name: String
    /// Formatted with the screen's locale, such as "24 de dezembro", or `nil` without a date.
    let formattedDate: String?
    let participantCount: Int
}
