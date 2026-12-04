/// Checks a draw result against BR-18 to BR-21: everyone draws exactly one other person and is
/// drawn by exactly one other person, restrictions hold and there are no mutual pairs.
///
/// `DrawService` runs it after every draw (BR-61), and `FirebaseGroupService` runs it again right
/// before writing, because there is no server code to check the draw (section 10.7).
enum AssignmentValidator {
    static func isValid(_ assignment: Assignment, for input: DrawInput) -> Bool {
        let participants = Set(input.participantIDs)
        let receiverByGiver = assignment.receiverByGiver

        let givers = Set(receiverByGiver.keys)
        let receivers = Set(receiverByGiver.values)
        let isBijection = receiverByGiver.count == participants.count
            && givers == participants
            && receivers == participants
        guard isBijection else { return false }

        return receiverByGiver.allSatisfy { giver, receiver in
            let drawsThemselves = giver == receiver
            let isForbidden = input.forbiddenGivers[receiver]?.contains(giver) ?? false
            let isMutualPair = receiverByGiver[receiver] == giver
            return !drawsThemselves && !isForbidden && !isMutualPair
        }
    }
}
