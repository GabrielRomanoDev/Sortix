import Foundation

/// Drives the list of the other participants, opened from the access screen (BR-57). Each person
/// shows how many suggestions they added and opens them, read only.
@MainActor
final class GroupMembersViewModel {
    enum Navigation {
        /// Someone else's suggestions, read only except for the organizer's removal (BR-63).
        case memberWishes(GroupAccess.Member, groupID: GroupID, isOrganizer: Bool, giftValue: GiftValueRange?)
    }

    var onStateChange: ((GroupMembersState) -> Void)?
    var onNavigation: ((Navigation) -> Void)?

    private(set) var state: GroupMembersState
    /// Reading the suggestion counts. Tests await it.
    private(set) var loadingTask: Task<Void, Never>?

    private let groupID: GroupID
    private let isOrganizer: Bool
    private let giftValue: GiftValueRange?
    private let wishService: any WishServiceProtocol

    /// - Parameters:
    ///   - members: Everyone except the link owner, in display order.
    ///   - isOrganizer: The link owner organizes the group.
    ///   - giftValue: Passed on to each person's suggestions.
    init(
        members: [GroupAccess.Member],
        groupID: GroupID,
        isOrganizer: Bool,
        giftValue: GiftValueRange?,
        wishService: any WishServiceProtocol
    ) {
        state = GroupMembersState(rows: members.map { GroupMembersState.Row(member: $0) })
        self.groupID = groupID
        self.isOrganizer = isOrganizer
        self.giftValue = giftValue
        self.wishService = wishService
    }

    deinit {
        loadingTask?.cancel()
    }

    func viewDidLoad() {
        loadWishCounts()
    }

    func didSelectMember(_ participantID: ParticipantID) {
        guard let row = state.rows.first(where: { $0.member.id == participantID }) else { return }
        onNavigation?(.memberWishes(row.member, groupID: groupID, isOrganizer: isOrganizer, giftValue: giftValue))
    }

    // MARK: - Loading

    /// One read per person, all at once. A failed read leaves that row without a count instead of
    /// blocking the list, which is already useful without the counts.
    private func loadWishCounts() {
        let memberIDs = state.rows.map(\.member.id)
        loadingTask = Task { [weak self, wishService, groupID] in
            let counts = await withTaskGroup(of: (ParticipantID, Int?).self) { group in
                for memberID in memberIDs {
                    group.addTask {
                        let wishes = try? await wishService.memberWishes(of: memberID, in: groupID)
                        return (memberID, wishes?.count)
                    }
                }
                var counts: [ParticipantID: Int] = [:]
                for await (memberID, count) in group {
                    counts[memberID] = count
                }
                return counts
            }
            guard !Task.isCancelled else { return }
            self?.didLoadWishCounts(counts)
        }
    }

    private func didLoadWishCounts(_ counts: [ParticipantID: Int]) {
        for index in state.rows.indices {
            state.rows[index].wishCount = counts[state.rows[index].member.id]
        }
        onStateChange?(state)
    }
}
