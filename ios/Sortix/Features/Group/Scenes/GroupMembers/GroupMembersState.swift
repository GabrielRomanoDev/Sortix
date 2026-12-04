/// Everything the "Sugestões dos outros participantes" screen shows (section 5.7a). The list comes
/// from the access screen, which already loaded it, so the screen has no loading or error state.
struct GroupMembersState: Equatable {
    /// Everyone in the group except the link owner, sorted by name.
    var members: [GroupAccess.Member] = []
}
