import UIKit

/// The blue top of the reveal: "VOCÊ TIROU" and the drawn name in large type.
/// It runs under the navigation bar to the top of the screen, with rounded bottom corners.
///
/// VoiceOver reads it as one element, "Você tirou Carla", the first on the screen.
final class RevealHeaderView: UIView {
    private let youDrewLabel = UILabel()
    private let nameLabel = UILabel()
    private let contentStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpBackground()
        setUpLabels()
        setUpLayout()
        isAccessibilityElement = true
        accessibilityTraits = .header
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; RevealHeaderView is built in code.")
    }

    /// - Parameter accessibilitySummary: "Você tirou Carla".
    func configure(youDrew: String, name: String, accessibilitySummary: String) {
        youDrewLabel.text = youDrew.uppercased()
        nameLabel.text = name
        accessibilityLabel = accessibilitySummary
    }

    /// Keeps the text below the navigation bar while the blue fills the space behind it.
    func pinContent(below guide: UILayoutGuide) {
        contentStack.topAnchor.constraint(equalTo: guide.topAnchor, constant: SpacingToken.xSmall).isActive = true
    }

    // MARK: - Setup

    private func setUpBackground() {
        backgroundColor = ColorToken.accent
        layer.cornerRadius = RadiusToken.revealHeader
        layer.cornerCurve = .continuous
        layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    }

    private func setUpLabels() {
        youDrewLabel.font = TypographyToken.sectionHeader
        youDrewLabel.textColor = ColorToken.onAccentSecondary
        nameLabel.font = TypographyToken.revealName
        nameLabel.textColor = ColorToken.onAccent
        [youDrewLabel, nameLabel].forEach { label in
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        [youDrewLabel, nameLabel].forEach { contentStack.addArrangedSubview($0) }
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = SpacingToken.xxSmall
        addSubviewsForAutoLayout(contentStack)
        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: SpacingToken.screenMargin),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -SpacingToken.screenMargin),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -SpacingToken.large)
        ])
    }
}
