import Foundation

/// Drives the list of the other participants, opened from the access screen (BR-57). Each person
/// opens their suggestions, read only.
@MainActor
final class GroupMembersViewModel {
    enum Navigation {
        /// Someone else's suggestions, read only.
        case memberWishes(GroupAccess.Member, groupID: GroupID)
    }

    var onNavigation: ((Navigation) -> Void)?

    let state: GroupMembersState

    private let groupID: GroupID

    /// - Parameter members: Everyone except the link owner, in display order.
    init(members: [GroupAccess.Member], groupID: GroupID) {
        state = GroupMembersState(members: members)
        self.groupID = groupID
    }

    func didSelectMember(_ participantID: ParticipantID) {
        guard let member = state.members.first(where: { $0.id == participantID }) else { return }
        onNavigation?(.memberWishes(member, groupID: groupID))
    }
}
