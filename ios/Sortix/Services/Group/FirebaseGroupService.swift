// The SDK does not mark its listener registration as `Sendable`; each stream only removes it once,
// when the consumer stops, as the SDK's own async sequence does.
@preconcurrency import FirebaseFirestore
import Foundation

/// The organizer's group operations on Firestore (section 13.3).
// `Firestore` is documented as thread-safe, which makes the unchecked conformance safe.
final class FirebaseGroupService: GroupServiceProtocol, @unchecked Sendable {
    /// Firestore accepts up to 500 writes per batch; 100 keeps each request small (section 13.3.1).
    static let maxWritesPerBatch = 100
    /// Each delete makes up to two reads in the rules, and a batch allows 20 (section 12.2).
    static let maxDeletesPerBatch = 10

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

    // MARK: - Status

    /// Reads the group once for its name, rules and creator, then follows the participants live
    /// (section 13.3.7). The group itself does not change in v1, so its own listener only watches
    /// for this device losing the organizer role (flow 4.10) or for the group going away.
    func observeGroup(_ groupID: GroupID) -> AsyncThrowingStream<OrganizerGroup, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task { [self] in
                do {
                    let (group, creatorUid) = try await readGroup(groupID)
                    try await withThrowingTaskGroup(of: Void.self) { tasks in
                        tasks.addTask {
                            for try await _ in self.groupRemovals(of: groupID) {}
                        }
                        tasks.addTask {
                            for try await participants in self.participantUpdates(of: groupID, creatorUid: creatorUid) {
                                continuation.yield(group.replacingParticipants(with: participants))
                            }
                        }
                        // Either listener ending stops the other one.
                        _ = try await tasks.next()
                        tasks.cancelAll()
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(
                        throwing: FirebaseErrorMapper.serviceError(from: error, operation: .observeGroup)
                    )
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    /// Records the completed send with the server time (section 13.3.6).
    func markLinkShared(groupID: GroupID, participantID: ParticipantID) async throws {
        do {
            try await firestore.document(FirestorePaths.participant(participantID, of: groupID))
                .updateData(["linkSharedAt": FieldValue.serverTimestamp()])
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .markLinkShared)
        }
    }

    /// The group without participants, plus the creator the participants query filters on.
    private func readGroup(_ groupID: GroupID) async throws -> (group: OrganizerGroup, creatorUid: String) {
        let snapshot = try await firestore.document(FirestorePaths.group(groupID)).getDocument()
        // Expiration is done by the clients: an expired group counts as gone (BR-51).
        guard let dto = try? snapshot.data(as: GroupDTO.self), dto.expiresAt > .now else {
            throw ServiceError.groupNotFound
        }
        let group = OrganizerGroup(
            id: groupID,
            name: dto.name,
            rules: dto.rules.rules,
            participants: [],
            recoveryToken: RecoveryToken(rawValue: dto.recoveryToken)
        )
        return (group, dto.creatorUid)
    }

    /// Finishes with an error when the group is deleted or this device is no longer its organizer.
    /// It never sends values.
    private func groupRemovals(of groupID: GroupID) -> AsyncThrowingStream<Void, any Error> {
        let reference = firestore.document(FirestorePaths.group(groupID))
        return AsyncThrowingStream { continuation in
            let registration = reference.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(throwing: error)
                } else if let snapshot, !snapshot.exists {
                    continuation.finish(throwing: ServiceError.groupNotFound)
                }
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }

    /// Anyone signed in can create a participant document, so only the ones written by the group's
    /// creator are read (section 11.2).
    private func participantUpdates(
        of groupID: GroupID,
        creatorUid: String
    ) -> AsyncThrowingStream<[OrganizerGroup.Participant], any Error> {
        let query = firestore.collection(FirestorePaths.participants(of: groupID))
            .whereField("creatorUid", isEqualTo: creatorUid)
        return AsyncThrowingStream { continuation in
            let registration = query.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(throwing: error)
                } else if let snapshot {
                    continuation.yield(snapshot.documents.compactMap(Self.makeParticipant))
                }
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }

    /// A send that the server has not confirmed yet shows with an estimated time, so the row
    /// changes right away. Documents that do not match the expected shape are skipped.
    private static func makeParticipant(from document: QueryDocumentSnapshot) -> OrganizerGroup.Participant? {
        guard let dto = try? document.data(as: ParticipantDTO.self, with: .estimate) else { return nil }
        return OrganizerGroup.Participant(
            id: ParticipantID(rawValue: document.documentID),
            name: dto.name,
            isOrganizer: dto.isOrganizer,
            token: AccessToken(rawValue: dto.token),
            linkSharedAt: dto.linkSharedAt,
            revealedAt: dto.revealedAt
        )
    }

    // MARK: - Delete

    /// Deletes everything the group owns, with the group last so the rules can still confirm the
    /// organizer in the earlier batches (section 13.3.8). Deleting a document that is already gone
    /// is accepted, so an interrupted deletion can start over.
    func deleteGroup(_ group: OrganizerGroup) async throws {
        do {
            let userID = try await authService.ensureSignedIn()
            try await confirmServerIsReachable(for: group.id)
            let contentPaths = group.participants.flatMap { participant in
                [
                    FirestorePaths.wishList(of: participant.id, in: group.id),
                    FirestorePaths.assignment(participant.token),
                    FirestorePaths.token(participant.token),
                    FirestorePaths.participant(participant.id, of: group.id)
                ]
            }
            try await delete(contentPaths)
            try await delete([
                FirestorePaths.recoveryToken(group.recoveryToken),
                FirestorePaths.membership(of: userID, in: group.id),
                FirestorePaths.group(group.id)
            ])
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .deleteGroup)
        }
    }

    /// Offline, Firestore queues the batches and waits for the connection without failing, which
    /// would leave the screen deleting forever. Reading the group from the server fails at once
    /// without internet, so the person gets the error and can retry (flow 4.11).
    private func confirmServerIsReachable(for groupID: GroupID) async throws {
        _ = try await firestore.document(FirestorePaths.group(groupID)).getDocument(source: .server)
    }

    /// Deletes in batches of `maxDeletesPerBatch`, one after the other. Paths contain tokens: never
    /// log them (BR-55).
    private func delete(_ paths: [String]) async throws {
        for start in stride(from: 0, to: paths.count, by: Self.maxDeletesPerBatch) {
            let batch = firestore.batch()
            for path in paths[start..<min(start + Self.maxDeletesPerBatch, paths.count)] {
                batch.deleteDocument(firestore.document(path))
            }
            try await batch.commit()
        }
    }

    // MARK: - Recovery

    func previewRecovery(token: RecoveryToken) async throws -> RecoveryPreview {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            let userID = try await authService.ensureSignedIn()
            let snapshot = try await firestore.document(FirestorePaths.recoveryToken(token)).getDocument()
            let recovery = try validRecovery(from: snapshot)
            return RecoveryPreview(
                groupID: GroupID(rawValue: recovery.groupId),
                groupName: recovery.groupName,
                eventDate: recovery.eventDate.flatMap(CalendarDate.init(isoString:)),
                isAlreadyOrganizer: recovery.organizerUid == userID.rawValue
            )
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .recoveryPreview)
        }
    }

    /// One batch, as the rules require: the recovery document and the group change together, this
    /// device gets the organizer's entry and the previous device loses it (section 13.3.10).
    func claimGroup(token: RecoveryToken) async throws -> GroupID {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            let userID = try await authService.ensureSignedIn()
            // From the server: offline, the batch would wait forever instead of failing.
            let recoveryReference = firestore.document(FirestorePaths.recoveryToken(token))
            let recovery = try validRecovery(from: try await recoveryReference.getDocument(source: .server))
            let groupID = GroupID(rawValue: recovery.groupId)
            guard recovery.organizerUid != userID.rawValue else { return groupID }

            let membership = MembershipDTO(
                groupId: recovery.groupId,
                role: .organizer,
                groupName: recovery.groupName,
                eventDate: recovery.eventDate,
                participantCount: recovery.participantCount,
                participantToken: recovery.organizerToken,
                recoveryToken: token.rawValue,
                expiresAt: recovery.expiresAt
            )
            let previousOrganizer = UserID(rawValue: recovery.organizerUid)
            let groupReference = firestore.document(FirestorePaths.group(groupID))
            let newMembership = firestore.document(FirestorePaths.membership(of: userID, in: groupID))
            let oldMembership = firestore.document(FirestorePaths.membership(of: previousOrganizer, in: groupID))
            let batch = firestore.batch()
            batch.updateData(["organizerUid": userID.rawValue], forDocument: recoveryReference)
            batch.updateData(["organizerUid": userID.rawValue], forDocument: groupReference)
            try batch.setData(from: membership, forDocument: newMembership)
            batch.deleteDocument(oldMembership)
            try await batch.commit()
            return groupID
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .claimGroup)
        }
    }

    /// A missing or expired recovery document is `.linkNotFound` (BR-51).
    private func validRecovery(from snapshot: DocumentSnapshot) throws -> RecoveryTokenDTO {
        guard let recovery = try? snapshot.data(as: RecoveryTokenDTO.self), recovery.expiresAt > .now else {
            throw ServiceError.linkNotFound
        }
        return recovery
    }

    // MARK: - Documents

    /// Participant, link and draw result of each participant (section 13.3.1, step 3).
    private func contentWrites(of request: CreateGroupRequest, userID: UserID) -> [DocumentWrite] {
        let namesByID = Dictionary(uniqueKeysWithValues: request.participants.map { ($0.id, $0.name) })
        let rules = GroupRulesDTO(request.rules)
        let members = request.participants.map { TokenDTO.Member(id: $0.id.rawValue, name: $0.name) }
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
                expiresAt: request.expiresAt,
                members: members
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
