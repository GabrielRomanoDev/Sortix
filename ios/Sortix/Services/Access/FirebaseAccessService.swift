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
                revealedAt: link.revealedAt,
                members: (link.members ?? []).map { member in
                    GroupAccess.Member(id: ParticipantID(rawValue: member.id), name: member.name)
                }
            )
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .openLink)
        }
    }

    func reveal(token: AccessToken) async throws -> RevealResult {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            _ = try await authService.ensureSignedIn()
            // From the server: offline, the write below would wait forever instead of failing.
            let linkSnapshot = try await firestore.document(FirestorePaths.token(token)).getDocument(source: .server)
            guard let link = try? linkSnapshot.data(as: TokenDTO.self), link.expiresAt > .now else {
                throw ServiceError.linkNotFound
            }
            if link.revealedAt == nil {
                try await recordFirstReveal(of: link, token: token)
            }
            let assignment = try await firestore.document(FirestorePaths.assignment(token))
                .getDocument()
                .data(as: AssignmentDTO.self)
            return RevealResult(
                groupID: GroupID(rawValue: link.groupId),
                receiverName: assignment.receiverName,
                rules: link.rules.rules,
                wishes: try await wishes(of: ParticipantID(rawValue: assignment.receiverId), in: link)
            )
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .reveal)
        }
    }

    /// Writes `revealedAt` on the link and on the participant together, as the rules require. The
    /// rules accept it only while `revealedAt` is empty, so if another device revealed in the
    /// meantime the refusal is ignored: the first reveal stays (BR-34).
    private func recordFirstReveal(of link: TokenDTO, token: AccessToken) async throws {
        let batch = firestore.batch()
        let now = FieldValue.serverTimestamp()
        batch.updateData(["revealedAt": now], forDocument: firestore.document(FirestorePaths.token(token)))
        let participantPath = FirestorePaths.participant(
            ParticipantID(rawValue: link.participantId),
            of: GroupID(rawValue: link.groupId)
        )
        batch.updateData(["revealedAt": now], forDocument: firestore.document(participantPath))
        do {
            try await batch.commit()
        } catch {
            let nsError = error as NSError
            guard nsError.domain == FirestoreErrorDomain,
                  nsError.code == FirestoreErrorCode.Code.permissionDenied.rawValue else { throw error }
        }
    }

    /// A list that does not exist yet means no suggestions (section 13.3.3).
    private func wishes(of receiverID: ParticipantID, in link: TokenDTO) async throws -> [Wish] {
        let path = FirestorePaths.wishList(of: receiverID, in: GroupID(rawValue: link.groupId))
        let snapshot = try await firestore.document(path).getDocument()
        guard snapshot.exists, let list = try? snapshot.data(as: WishListDTO.self) else { return [] }
        return list.sortedWishes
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
