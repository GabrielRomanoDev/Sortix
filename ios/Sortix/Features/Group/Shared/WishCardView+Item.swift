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

    /// Adds the options of someone else's suggestion: "Denunciar" always and "Remover sugestão"
    /// only when `onRemove` is given (BR-62, BR-63). Assign both closures with `[weak self]`.
    func setOptions(onReport: @escaping @MainActor () -> Void, onRemove: (@MainActor () -> Void)?) {
        var actions = [
            UIAction(title: String(localized: .wishCardOptionsReport), image: IconToken.report.image) { _ in
                onReport()
            }
        ]
        if let onRemove {
            actions.append(UIAction(
                title: String(localized: .wishCardOptionsRemove),
                image: IconToken.trash.image,
                attributes: .destructive
            ) { _ in
                onRemove()
            })
        }
        setOptionsMenu(
            UIMenu(children: actions),
            accessibilityLabel: String(localized: .wishCardOptionsAccessibilityLabel)
        )
    }
}
