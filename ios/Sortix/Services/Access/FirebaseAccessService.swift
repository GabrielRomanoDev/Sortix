import FirebaseFirestore
import Foundation

/// Personal links on Firestore (section 13.3.2).
// `Firestore` is documented as thread-safe, which makes the unchecked conformance safe.
final class FirebaseAccessService: AccessServiceProtocol, @unchecked Sendable {
    private let firestore: Firestore
    private let authService: any AuthServiceProtocol

    init(firestore: Firestore, authService: any AuthServiceProtocol) {
        self.firestore = firestore
        self.authService = authService
    }

    func groupAccess(token: AccessToken) async throws -> GroupAccess {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            let userID = try await authService.ensureSignedIn()
            let snapshot = try await firestore.document(FirestorePaths.token(token)).getDocument()
            // A missing document fails to decode. Expiration is done by the clients (BR-51).
            guard let link = try? snapshot.data(as: TokenDTO.self), link.expiresAt > .now else {
                removeMemberships(with: token, of: userID)
                throw ServiceError.linkNotFound
            }
            try await addMembershipIfNeeded(for: link, token: token, userID: userID)
            return GroupAccess(
                groupID: GroupID(rawValue: link.groupId),
                participantID: ParticipantID(rawValue: link.participantId),
                groupName: link.groupName,
                rules: link.rules.rules,
                participantName: link.participantName,
                isOrganizer: link.isOrganizer,
                participantCount: link.participantCount,
                revealedAt: link.revealedAt
            )
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .openLink)
        }
    }

    /// An existing entry (the organizer's, or another link of the same group) is kept as it is.
    /// The new entry is not awaited: offline, Firestore keeps it and sends it later, and the
    /// screen should not wait for it (BR-36).
    private func addMembershipIfNeeded(for link: TokenDTO, token: AccessToken, userID: UserID) async throws {
        let groupID = GroupID(rawValue: link.groupId)
        let reference = firestore.document(FirestorePaths.membership(of: userID, in: groupID))
        let existing = try await reference.getDocument()
        guard !existing.exists else { return }
        let membership = MembershipDTO(
            groupId: link.groupId,
            role: .participant,
            groupName: link.groupName,
            eventDate: link.rules.eventDate,
            participantCount: link.participantCount,
            participantToken: token.rawValue,
            recoveryToken: nil,
            expiresAt: link.expiresAt
        )
        try reference.setData(from: membership)
    }

    /// A link that no longer works takes its group out of the list (flow 4.5). A failure is left
    /// to the daily cleanup job.
    private func removeMemberships(with token: AccessToken, of userID: UserID) {
        let query = firestore.collection(FirestorePaths.memberships(of: userID))
            .whereField("participantToken", isEqualTo: token.rawValue)
        query.getDocuments { snapshot, _ in
            snapshot?.documents.forEach { $0.reference.delete() }
        }
    }
}
