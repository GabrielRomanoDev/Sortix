import UIKit

/// One participant on the status list: avatar, name, link status and, when there is something to
/// do, a capsule button ("Enviar", "Reenviar" or "Meu sorteio").
///
/// VoiceOver reads the row as one element, and the button becomes a custom action of the row.
final class ParticipantStatusCell: UICollectionViewListCell {
    enum Action: Equatable {
        /// "Enviar" or "Reenviar", outlined, with the share symbol.
        case share(title: String, accessibilityLabel: String)
        /// "Meu sorteio", filled.
        case myDraw(title: String)
    }

    private let avatarView = AvatarView(diameter: SizeToken.avatarMedium)
    private let nameLabel = UILabel()
    private let statusLabel = UILabel()
    private let actionButton = UIButton(configuration: .plain())
    private var onAction: (@MainActor () -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLabels()
        setUpActionButton()
        setUpLayout()
        isAccessibilityElement = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; ParticipantStatusCell is built in code.")
    }

    /// - Parameters:
    ///   - action: The button to show, or `nil` for none.
    ///   - accessibilityLabel: The whole row, such as "Ana, Link enviado".
    ///   - onAction: Called by the button and by its VoiceOver action. Assign it with `[weak self]`.
    func configure(
        name: String,
        status: String,
        colors: ColorToken.AvatarColors,
        action: Action?,
        accessibilityLabel: String,
        onAction: @escaping @MainActor () -> Void
    ) {
        avatarView.configure(name: name, colors: colors)
        nameLabel.text = name
        statusLabel.text = status
        self.onAction = onAction
        self.accessibilityLabel = accessibilityLabel
        setAction(action)
    }

    // MARK: - Action

    private func setAction(_ action: Action?) {
        actionButton.isHidden = action == nil
        guard let action else {
            accessibilityCustomActions = nil
            return
        }
        switch action {
        case .share(let title, let accessibilityLabel):
            actionButton.configuration = makeOutlinedConfiguration(title: title)
            accessibilityCustomActions = [makeCustomAction(named: accessibilityLabel)]
        case .myDraw(let title):
            actionButton.configuration = makeFilledConfiguration(title: title)
            accessibilityCustomActions = [makeCustomAction(named: title)]
        }
    }

    private func makeCustomAction(named name: String) -> UIAccessibilityCustomAction {
        UIAccessibilityCustomAction(name: name) { [weak self] _ in
            self?.onAction?()
            return true
        }
    }

    private func makeOutlinedConfiguration(title: String) -> UIButton.Configuration {
        var configuration = makeBaseConfiguration(title: title)
        configuration.image = IconToken.share.image
        configuration.imagePadding = SpacingToken.xxSmall
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(
            textStyle: .footnote,
            scale: .medium
        )
        configuration.baseForegroundColor = ColorToken.accent
        configuration.background.backgroundColor = ColorToken.surface
        configuration.background.strokeColor = ColorToken.accent
        configuration.background.strokeWidth = SizeToken.outlineWidth
        return configuration
    }

    private func makeFilledConfiguration(title: String) -> UIButton.Configuration {
        var configuration = makeBaseConfiguration(title: title)
        configuration.baseForegroundColor = ColorToken.onAccent
        configuration.background.backgroundColor = ColorToken.accent
        return configuration
    }

    /// The capsule is drawn smaller than the button, so it looks compact while the button keeps a
    /// 44 pt touch target.
    private func makeBaseConfiguration(title: String) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.title = title
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: SpacingToken.xSmall,
            leading: SpacingToken.small,
            bottom: SpacingToken.xSmall,
            trailing: SpacingToken.small
        )
        configuration.background.backgroundInsets = NSDirectionalEdgeInsets(
            top: SpacingToken.xxSmall,
            leading: 0,
            bottom: SpacingToken.xxSmall,
            trailing: 0
        )
        let font = TypographyToken.smallButton
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = font
            return attributes
        }
        return configuration
    }

    // MARK: - Setup

    private func setUpLabels() {
        nameLabel.font = TypographyToken.body
        nameLabel.textColor = ColorToken.textPrimary
        statusLabel.font = TypographyToken.footnote
        statusLabel.textColor = ColorToken.textSecondary
        [nameLabel, statusLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpActionButton() {
        actionButton.addAction(UIAction { [weak self] _ in
            self?.onAction?()
        }, for: .primaryActionTriggered)
        actionButton.setContentHuggingPriority(.required, for: .horizontal)
        actionButton.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpLayout() {
        let labelsStack = UIStackView(arrangedSubviews: [nameLabel, statusLabel])
        labelsStack.axis = .vertical
        labelsStack.spacing = SpacingToken.xxSmall / 2

        let row = UIStackView(arrangedSubviews: [avatarView, labelsStack, actionButton])
        row.spacing = SpacingToken.small
        row.alignment = .center
        contentView.addSubviewsForAutoLayout(row)

        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.xSmall,
            leading: SpacingToken.medium,
            bottom: SpacingToken.xSmall,
            trailing: SpacingToken.small
        )
        NSLayoutConstraint.activate(row.constraintsPinningEdges(to: contentView, insets: insets) + [
            actionButton.heightAnchor.constraint(greaterThanOrEqualToConstant: SizeToken.minimumTouchTarget),
            separatorLayoutGuide.leadingAnchor.constraint(equalTo: labelsStack.leadingAnchor)
        ])
    }
}
