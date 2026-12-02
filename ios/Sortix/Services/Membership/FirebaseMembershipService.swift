// The SDK does not mark its listener registration as `Sendable`; the stream only removes it once,
// when the consumer stops, as the SDK's own async sequence does.
@preconcurrency import FirebaseFirestore
import Foundation

/// The group list on Firestore, kept up to date by a snapshot listener (section 13.3).
// `Firestore` is documented as thread-safe, which makes the unchecked conformance safe.
final class FirebaseMembershipService: MembershipServiceProtocol, @unchecked Sendable {
    private let firestore: Firestore

    init(firestore: Firestore) {
        self.firestore = firestore
    }

    /// Without internet, the listener answers from the local cache, so the last known list shows.
    func observeMemberships(of userID: UserID) -> AsyncThrowingStream<[Membership], any Error> {
        let query = firestore.collection(FirestorePaths.memberships(of: userID))
        return AsyncThrowingStream { continuation in
            let registration = query.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(
                        throwing: FirebaseErrorMapper.serviceError(from: error, operation: .observeMemberships)
                    )
                } else if let snapshot {
                    continuation.yield(snapshot.documents.compactMap(Self.makeMembership))
                }
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }

    func removeMembership(groupID: GroupID, of userID: UserID) async throws {
        do {
            try await firestore.document(FirestorePaths.membership(of: userID, in: groupID)).delete()
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .removeMembership)
        }
    }

    /// Entries that do not match the expected shape are skipped instead of breaking the whole list.
    private static func makeMembership(from document: QueryDocumentSnapshot) -> Membership? {
        guard let dto = try? document.data(as: MembershipDTO.self, with: .estimate) else { return nil }
        return Membership(
            groupID: GroupID(rawValue: dto.groupId),
            role: dto.role == .organizer ? .organizer : .participant,
            groupName: dto.groupName,
            eventDate: dto.eventDate.flatMap(CalendarDate.init(isoString:)),
            participantCount: dto.participantCount,
            participantToken: AccessToken(rawValue: dto.participantToken),
            recoveryToken: dto.recoveryToken.map(RecoveryToken.init),
            joinedAt: dto.joinedAt,
            expiresAt: dto.expiresAt
        )
    }
}
