/// Everything the "Sugestões dos outros participantes" screen shows (section 5.7a). The people come
/// from the access screen, which already loaded them, so the screen opens with the list at once and
/// fills in each person's suggestion count as it arrives.
struct GroupMembersState: Equatable {
    struct Row: Equatable {
        let member: GroupAccess.Member
        /// `nil` while loading, or when that read failed: the row then shows the name alone.
        var wishCount: Int?
    }

    /// Everyone in the group except the link owner, sorted by name.
    var rows: [Row] = []
}
