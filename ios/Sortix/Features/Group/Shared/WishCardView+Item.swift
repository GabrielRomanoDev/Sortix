import UIKit

extension WishCardView {
    /// Shows a suggestion with the localized pills and link hint.
    /// - Parameter onOpenLink: Called by the link line. Assign it with `[weak self]`.
    func configure(with wish: WishItem, onOpenLink: @escaping @MainActor () -> Void) {
        let pills = [
            wish.size.map { String(localized: .wishSize($0)) },
            wish.color.map { String(localized: .wishColor($0)) }
        ].compactMap { $0 }
        configure(
            description: wish.description,
            pills: pills,
            notes: wish.notes,
            linkDomain: wish.linkDomain,
            linkAccessibilityHint: String(localized: .wishLinkAccessibilityHint),
            onOpenLink: onOpenLink
        )
    }
}
