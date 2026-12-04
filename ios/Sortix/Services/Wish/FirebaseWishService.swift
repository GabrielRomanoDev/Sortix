@preconcurrency import FirebaseFirestore
import Foundation

/// Suggestions on Firestore (sections 13.3.4 and 13.3.5).
///
/// Every change is one transaction on `groups/{g}/wishLists/{p}` that also touches
/// `tokens/{token}.wishesUpdatedAt`, which proves to the rules that the caller holds the link.
// `Firestore` is documented as thread-safe, which makes the unchecked conformance safe.
final class FirebaseWishService: WishServiceProtocol, @unchecked Sendable {
    /// The fields of a suggestion after trimming and normalization, empty optionals removed.
    private struct WishFields: Sendable {
        let description: String
        let size: String?
        let color: String?
        let notes: String?
        let link: String?
    }

    private enum WishChange: Sendable {
        case add(WishID, WishFields, Date)
        case update(WishID, WishFields, Date)
        case remove(WishID)
    }

    private let firestore: Firestore
    private let authService: any AuthServiceProtocol

    init(firestore: Firestore, authService: any AuthServiceProtocol) {
        self.firestore = firestore
        self.authService = authService
    }

    func myWishes(token: AccessToken) async throws -> [Wish] {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            _ = try await authService.ensureSignedIn()
            let snapshot = try await firestore.document(FirestorePaths.token(token)).getDocument()
            let link = try validLink(from: snapshot)
            let listPath = FirestorePaths.wishList(of: link.participantID, in: link.groupID)
            let list = try await firestore.document(listPath).getDocument()
            guard list.exists, let dto = try? list.data(as: WishListDTO.self) else { return [] }
            return dto.sortedWishes
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .loadWishes)
        }
    }

    func memberWishes(of participantID: ParticipantID, in groupID: GroupID) async throws -> [Wish] {
        do {
            _ = try await authService.ensureSignedIn()
            let path = FirestorePaths.wishList(of: participantID, in: groupID)
            let list = try await firestore.document(path).getDocument()
            guard list.exists, let dto = try? list.data(as: WishListDTO.self) else { return [] }
            return dto.sortedWishes
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .loadWishes)
        }
    }

    func addWish(_ draft: WishDraft, token: AccessToken) async throws -> Wish {
        let fields = try normalizedFields(of: draft)
        let wishID = WishID(rawValue: UUID().uuidString)
        let now = Date.now
        try await change(.add(wishID, fields, now), token: token)
        return makeWish(id: wishID, fields: fields, createdAt: now)
    }

    func updateWish(_ wish: Wish, with draft: WishDraft, token: AccessToken) async throws -> Wish {
        let fields = try normalizedFields(of: draft)
        try await change(.update(wish.id, fields, .now), token: token)
        return makeWish(id: wish.id, fields: fields, createdAt: wish.createdAt)
    }

    func removeWish(_ wishID: WishID, token: AccessToken) async throws {
        try await change(.remove(wishID), token: token)
    }

    func removeMemberWish(_ wishID: WishID, of participantID: ParticipantID, in groupID: GroupID) async throws {
        do {
            _ = try await authService.ensureSignedIn()
            let listReference = firestore.document(FirestorePaths.wishList(of: participantID, in: groupID))
            _ = try await firestore.runTransaction { transaction, errorPointer in
                do {
                    let list = try transaction.getDocument(listReference)
                    var wishes = list.get("wishes") as? [String: Any] ?? [:]
                    guard wishes[wishID.rawValue] != nil else { return nil }
                    wishes[wishID.rawValue] = nil
                    // `expiresAt` keeps its stored value, as the rules require.
                    transaction.updateData([
                        "wishes": wishes,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: listReference)
                } catch {
                    errorPointer?.pointee = error as NSError
                }
                return nil
            }
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .moderateWish)
        }
    }

    // MARK: - Transaction

    private func change(_ change: WishChange, token: AccessToken) async throws {
        guard AccessTokenGenerator.isWellFormed(token.rawValue) else {
            throw ServiceError.invalidToken
        }
        do {
            _ = try await authService.ensureSignedIn()
            // From the server: offline, it fails at once instead of waiting for the transaction.
            let tokenReference = firestore.document(FirestorePaths.token(token))
            let snapshot = try await tokenReference.getDocument(source: .server)
            let link = try validLink(from: snapshot)
            // The raw value, so the copy matches the link exactly, as the rules require.
            guard let expiresAt = snapshot.get("expiresAt") as? Timestamp else {
                throw ServiceError.linkNotFound
            }
            let listReference = firestore.document(FirestorePaths.wishList(of: link.participantID, in: link.groupID))
            _ = try await firestore.runTransaction { transaction, errorPointer in
                do {
                    let list = try transaction.getDocument(listReference)
                    var wishes = list.get("wishes") as? [String: Any] ?? [:]
                    try Self.apply(change, to: &wishes)
                    transaction.setData([
                        "wishes": wishes,
                        "updatedAt": FieldValue.serverTimestamp(),
                        "expiresAt": expiresAt
                    ], forDocument: listReference)
                    transaction.updateData(
                        ["wishesUpdatedAt": FieldValue.serverTimestamp()],
                        forDocument: tokenReference
                    )
                } catch {
                    errorPointer?.pointee = error as NSError
                }
                return nil
            }
        } catch {
            throw FirebaseErrorMapper.serviceError(from: error, operation: .changeWish)
        }
    }

    /// Changes the `wishes` map the way section 13.3.5 describes. Other entries keep their stored
    /// values untouched.
    private static func apply(_ change: WishChange, to wishes: inout [String: Any]) throws {
        switch change {
        case .add(let wishID, let fields, let date):
            guard wishes.count < FieldLimits.maxWishes else { throw ServiceError.wishLimitReached }
            wishes[wishID.rawValue] = entry(for: fields, createdAt: Timestamp(date: date), updatedAt: date)
        case .update(let wishID, let fields, let date):
            guard let existing = wishes[wishID.rawValue] as? [String: Any] else { throw ServiceError.wishNotFound }
            let createdAt = existing["createdAt"] ?? Timestamp(date: date)
            wishes[wishID.rawValue] = entry(for: fields, createdAt: createdAt, updatedAt: date)
        case .remove(let wishID):
            wishes[wishID.rawValue] = nil
        }
    }

    /// Optional fields that are not filled in are left out, as the rules expect.
    private static func entry(for fields: WishFields, createdAt: Any, updatedAt: Date) -> [String: Any] {
        var entry: [String: Any] = [
            "description": fields.description,
            "createdAt": createdAt,
            "updatedAt": Timestamp(date: updatedAt)
        ]
        entry["size"] = fields.size
        entry["color"] = fields.color
        entry["notes"] = fields.notes
        entry["link"] = fields.link
        return entry
    }

    // MARK: - Helpers

    /// The link's group and participant. A missing or expired link is `.linkNotFound` (BR-51).
    private func validLink(from snapshot: DocumentSnapshot) throws -> (groupID: GroupID, participantID: ParticipantID) {
        guard let link = try? snapshot.data(as: TokenDTO.self), link.expiresAt > .now else {
            throw ServiceError.linkNotFound
        }
        return (GroupID(rawValue: link.groupId), ParticipantID(rawValue: link.participantId))
    }

    /// The form checks the same rules first, so an invalid draft here is a programming error that
    /// surfaces as `.unknown`.
    private func normalizedFields(of draft: WishDraft) throws -> WishFields {
        guard WishValidator.isValid(draft) else { throw ServiceError.unknown }
        return WishFields(
            description: draft.description.trimmed,
            size: optional(draft.size),
            color: optional(draft.color),
            notes: optional(draft.notes),
            link: draft.link.isBlank ? nil : LinkNormalizer.normalize(draft.link)
        )
    }

    private func optional(_ text: String) -> String? {
        let trimmed = text.trimmed
        return trimmed.isEmpty ? nil : trimmed
    }

    private func makeWish(id: WishID, fields: WishFields, createdAt: Date) -> Wish {
        Wish(
            id: id,
            description: fields.description,
            size: fields.size,
            color: fields.color,
            notes: fields.notes,
            link: fields.link.flatMap(URL.init(string:)),
            createdAt: createdAt
        )
    }
}
