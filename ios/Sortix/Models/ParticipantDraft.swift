/// A participant being added in the creation flow.
struct ParticipantDraft: Identifiable, Equatable, Sendable {
    let id: ParticipantID
    var name: String
    let isOrganizer: Bool
    /// Who cannot draw this participant (BR-14). Restrictions live on the participant who is drawn.
    var forbiddenGiverIDs: Set<ParticipantID> = []
    /// Digits for `wa.me`, when the participant came from the address book with a phone number.
    /// Kept only on the organizer's device, never sent to the server (BR-60).
    var whatsAppNumber: String?
}
