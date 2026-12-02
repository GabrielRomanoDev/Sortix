import Foundation

/// One gift suggestion, ready to display.
struct WishItem: Equatable {
    let id: WishID
    let description: String
    let size: String?
    let color: String?
    let notes: String?
    let link: URL?
    /// The link's site without "www.", such as "amazon.com.br", shown instead of the full link.
    let linkDomain: String?

    init(_ wish: Wish) {
        id = wish.id
        description = wish.description
        size = wish.size
        color = wish.color
        notes = wish.notes
        link = wish.link
        linkDomain = wish.link?.host().map { host in
            host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        }
    }
}
