import Foundation

/// A saved gift suggestion (section 11.2). Optional fields are `nil` when not filled in.
struct Wish: Equatable, Sendable {
    let id: WishID
    let description: String
    let size: String?
    let color: String?
    let notes: String?
    /// Already normalized to `http` or `https` when saved (BR-39).
    let link: URL?
    /// Lists are sorted by it.
    let createdAt: Date
}
