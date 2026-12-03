import UIKit

/// "Guarde seu link de recuperação" at the top of the status list, with the "Guardar link"
/// button (BR-46). It stays until the organizer shares the link once.
final class RecoveryCardCell: UICollectionViewListCell {
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private lazy var saveButton = PrimaryButton(
        title: "",
        image: IconToken.share.image,
        style: .outlined,
        action: { [weak self] in self?.onSave?() }
    )
    private var onSave: (@MainActor () -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLabels()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; RecoveryCardCell is built in code.")
    }

    /// - Parameter onSave: Called by "Guardar link". Assign it with `[weak self]`.
    func configure(title: String, message: String, action: String, onSave: @escaping @MainActor () -> Void) {
        titleLabel.text = title
        messageLabel.text = message
        saveButton.setTitle(action)
        self.onSave = onSave
    }

    // MARK: - Setup

    private func setUpLabels() {
        titleLabel.font = TypographyToken.headline
        titleLabel.textColor = ColorToken.textPrimary
        titleLabel.accessibilityTraits = .header
        messageLabel.font = TypographyToken.subheadline
        messageLabel.textColor = ColorToken.textSecondary
        [titleLabel, messageLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        var background = UIBackgroundConfiguration.listGroupedCell()
        background.backgroundColor = ColorToken.warningSoft
        backgroundConfiguration = background

        let stack = UIStackView(arrangedSubviews: [titleLabel, messageLabel, saveButton])
        stack.axis = .vertical
        stack.spacing = SpacingToken.xSmall
        stack.setCustomSpacing(SpacingToken.small, after: messageLabel)
        contentView.addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.medium,
            leading: SpacingToken.medium,
            bottom: SpacingToken.medium,
            trailing: SpacingToken.medium
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: contentView, insets: insets))
    }
}
