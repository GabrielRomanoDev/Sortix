import Foundation

/// `groups/{groupId}/wishLists/{participantId}`, all suggestions of one participant (section 11.2).
struct WishListDTO: Codable {
    struct WishDTO: Codable {
        let description: String
        let size: String?
        let color: String?
        let notes: String?
        let link: String?
        let createdAt: Date
        let updatedAt: Date
    }

    /// Keyed by the suggestion's ID.
    let wishes: [String: WishDTO]
    let updatedAt: Date?
    let expiresAt: Date

    /// The suggestions as the app uses them, oldest first.
    var sortedWishes: [Wish] {
        wishes
            .map { id, wish in
                Wish(
                    id: WishID(rawValue: id),
                    description: wish.description,
                    size: wish.size,
                    color: wish.color,
                    notes: wish.notes,
                    link: wish.link.flatMap(URL.init(string:)),
                    createdAt: wish.createdAt
                )
            }
            .sorted { $0.createdAt < $1.createdAt }
    }
}
