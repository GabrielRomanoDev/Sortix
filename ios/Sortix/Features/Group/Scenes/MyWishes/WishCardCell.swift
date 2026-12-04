import UIKit

/// A suggestion card in a list cell. The list gives the cell its background and rounded corners,
/// so the card itself is transparent.
final class WishCardCell: UICollectionViewListCell {
    let cardView = WishCardView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; WishCardCell is built in code.")
    }

    private func setUpLayout() {
        cardView.backgroundColor = .clear
        contentView.addSubviewsForAutoLayout(cardView)
        NSLayoutConstraint.activate(cardView.constraintsPinningEdges(to: contentView))
    }
}
