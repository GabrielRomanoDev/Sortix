import FirebaseFirestore
import Foundation

/// The organizer's group operations on Firestore (section 13.3).
// `Firestore` is documented as thread-safe, which makes the unchecked conformance safe.
final class FirebaseGroupService: GroupServiceProtocol, @unchecked Sendable {
    /// Firestore accepts up to 500 writes per batch; 100 keeps each request small (section 13.3.1).
    static let maxWritesPerBatch = 100

    /// One document to write in a batch. The path contains tokens: never log it (BR-55).
    private struct DocumentWrite {
        let path: String
        let document: any Encodable
    }

    private let firestore: Firestore
    private let authService: any AuthServiceProtocol

    init(firestore: Firestore, authService: any AuthServiceProtocol) {
        self.firestore = firestore
        self.authService = authService
    }

    // MARK: - Create

    /// Writes the content batches and then the commit batch (section 13.3.1). The group only shows
    /// in the list after the commit batch, so an interrupted creation leaves nothing visible.
    func createGroup(_ request: CreateGroupRequest) async throws -> CreatedGroup {
        // There is no server code, so this is the only check of the draw (BR-23).
        guard AssignmentValidator.isValid(request.assignment, for: request.drawInput) else {
            throw ServiceError.unknown
        }
        do {
            let userID = try await authService.ensureSignedIn()
            try await write(contentWrites(of: request, userID: userID))
            try await writeCommitBatch(of: request, userID: userID)
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .createGroup)
        }
        return CreatedGroup(
            groupID: request.groupID,
            tokensByParticipant: Dictionary(uniqueKeysWithValues: request.participants.map { ($0.id, $0.token) }),
            recoveryToken: request.recoveryToken
        )
    }

    /// Writes in batches of `maxWritesPerBatch`, one after the other.
    private func write(_ writes: [DocumentWrite]) async throws {
        for start in stride(from: 0, to: writes.count, by: Self.maxWritesPerBatch) {
            let batch = firestore.batch()
            for write in writes[start..<min(start + Self.maxWritesPerBatch, writes.count)] {
                try batch.setData(from: write.document, forDocument: firestore.document(write.path))
            }
            try await batch.commit()
        }
    }

    private func writeCommitBatch(of request: CreateGroupRequest, userID: UserID) async throws {
        let batch = firestore.batch()
        for write in commitWrites(of: request, userID: userID) {
            try batch.setData(from: write.document, forDocument: firestore.document(write.path))
        }
        do {
            try await batch.commit()
        } catch where isPermissionDenied(error) {
            // On a retry after the first commit reached the server, the group exists, so writing it
            // again counts as an update and the rules refuse it: the creation already succeeded (BR-26).
            guard try await isGroupOrganized(by: userID, groupID: request.groupID) else { throw error }
        }
    }

    /// Reading a group that does not exist is refused by the rules, which also means "not created".
    private func isGroupOrganized(by userID: UserID, groupID: GroupID) async throws -> Bool {
        do {
            let snapshot = try await firestore.document(FirestorePaths.group(groupID)).getDocument()
            return snapshot.exists && snapshot.get("organizerUid") as? String == userID.rawValue
        } catch where isPermissionDenied(error) {
            return false
        }
    }

    private func isPermissionDenied(_ error: any Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == FirestoreErrorDomain
            && nsError.code == FirestoreErrorCode.Code.permissionDenied.rawValue
    }

    // MARK: - Documents

    /// Participant, link and draw result of each participant (section 13.3.1, step 3).
    private func contentWrites(of request: CreateGroupRequest, userID: UserID) -> [DocumentWrite] {
        let namesByID = Dictionary(uniqueKeysWithValues: request.participants.map { ($0.id, $0.name) })
        let rules = GroupRulesDTO(request.rules)
        return request.participants.flatMap { participant -> [DocumentWrite] in
            let receiverID = request.assignment.receiverByGiver[participant.id]
            let forbiddenGiverIDs = request.participants.map(\.id).filter(participant.forbiddenGiverIDs.contains)
            let participantDocument = ParticipantDTO(
                name: participant.name,
                normalizedName: NameNormalizer.normalize(participant.name),
                isOrganizer: participant.isOrganizer,
                token: participant.token.rawValue,
                forbiddenGiverIds: forbiddenGiverIDs.map(\.rawValue),
                creatorUid: userID.rawValue,
                expiresAt: request.expiresAt
            )
            let tokenDocument = TokenDTO(
                groupId: request.groupID.rawValue,
                participantId: participant.id.rawValue,
                participantName: participant.name,
                isOrganizer: participant.isOrganizer,
                groupName: request.name,
                rules: rules,
                participantCount: request.participants.count,
                creatorUid: userID.rawValue,
                expiresAt: request.expiresAt
            )
            let assignmentDocument = AssignmentDTO(
                groupId: request.groupID.rawValue,
                isOrganizer: participant.isOrganizer,
                receiverId: receiverID?.rawValue ?? "",
                receiverName: receiverID.flatMap { namesByID[$0] } ?? "",
                creatorUid: userID.rawValue,
                expiresAt: request.expiresAt
            )
            return [
                DocumentWrite(
                    path: FirestorePaths.participant(participant.id, of: request.groupID),
                    document: participantDocument
                ),
                DocumentWrite(path: FirestorePaths.token(participant.token), document: tokenDocument),
                DocumentWrite(path: FirestorePaths.assignment(participant.token), document: assignmentDocument)
            ]
        }
    }

    /// Group, recovery link and the organizer's list entry (section 13.3.1, step 4).
    private func commitWrites(of request: CreateGroupRequest, userID: UserID) -> [DocumentWrite] {
        let organizerToken = request.organizer?.token.rawValue ?? ""
        let eventDate = request.rules.eventDate?.isoString
        let group = GroupDTO(
            name: request.name,
            creatorUid: userID.rawValue,
            organizerUid: userID.rawValue,
            recoveryToken: request.recoveryToken.rawValue,
            rules: GroupRulesDTO(request.rules),
            participantCount: request.participants.count,
            expiresAt: request.expiresAt
        )
        let recoveryToken = RecoveryTokenDTO(
            groupId: request.groupID.rawValue,
            groupName: request.name,
            eventDate: eventDate,
            participantCount: request.participants.count,
            organizerUid: userID.rawValue,
            organizerToken: organizerToken,
            creatorUid: userID.rawValue,
            expiresAt: request.expiresAt
        )
        let membership = MembershipDTO(
            groupId: request.groupID.rawValue,
            role: .organizer,
            groupName: request.name,
            eventDate: eventDate,
            participantCount: request.participants.count,
            participantToken: organizerToken,
            recoveryToken: request.recoveryToken.rawValue,
            expiresAt: request.expiresAt
        )
        return [
            DocumentWrite(path: FirestorePaths.group(request.groupID), document: group),
            DocumentWrite(path: FirestorePaths.recoveryToken(request.recoveryToken), document: recoveryToken),
            DocumentWrite(path: FirestorePaths.membership(of: userID, in: request.groupID), document: membership)
        ]
    }
}
