import Foundation
import Testing
@testable import Sortix

struct CreateGroupRequestTests {
    private func participant(
        _ name: String,
        isOrganizer: Bool = false,
        forbidden: [String] = []
    ) -> CreateGroupRequest.Participant {
        CreateGroupRequest.Participant(
            id: ParticipantID(rawValue: name),
            name: name,
            isOrganizer: isOrganizer,
            token: AccessToken(rawValue: "token-\(name)"),
            forbiddenGiverIDs: Set(forbidden.map(ParticipantID.init))
        )
    }

    private func makeRequest() -> CreateGroupRequest {
        CreateGroupRequest(
            groupID: GroupID(rawValue: "group"),
            name: "Família",
            rules: GroupRules(),
            participants: [
                participant("Carla", isOrganizer: true),
                participant("Ana", forbidden: ["Bruno"]),
                participant("Bruno")
            ],
            assignment: Assignment(receiverByGiver: [:]),
            recoveryToken: RecoveryToken(rawValue: "recovery"),
            expiresAt: .now
        )
    }

    @Test func drawInputKeepsListOrderAndRestrictions() {
        let input = makeRequest().drawInput

        #expect(input.participantIDs.map(\.rawValue) == ["Carla", "Ana", "Bruno"])
        #expect(input.forbiddenGivers[ParticipantID(rawValue: "Ana")] == [ParticipantID(rawValue: "Bruno")])
        #expect(input.forbiddenGivers[ParticipantID(rawValue: "Carla")] == [])
    }

    @Test func organizerIsTheFlaggedParticipant() {
        #expect(makeRequest().organizer?.name == "Carla")
    }
}
