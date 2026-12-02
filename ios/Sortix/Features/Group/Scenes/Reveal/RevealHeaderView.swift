import UIKit

/// The green top of the reveal: "VOCÊ TIROU", the drawn name in large type and the rules line.
/// It runs under the navigation bar to the top of the screen, with rounded bottom corners.
///
/// VoiceOver reads it as one element, "Você tirou Carla", the first on the screen.
final class RevealHeaderView: UIView {
    private let youDrewLabel = UILabel()
    private let nameLabel = UILabel()
    private let summaryLabel = UILabel()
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

    /// - Parameters:
    ///   - accessibilitySummary: "Você tirou Carla".
    ///   - summary: The rules line, or `nil` without rules to show.
    func configure(youDrew: String, name: String, summary: String?, accessibilitySummary: String) {
        youDrewLabel.text = youDrew.uppercased()
        nameLabel.text = name
        summaryLabel.text = summary
        summaryLabel.isHidden = summary == nil
        accessibilityLabel = accessibilitySummary
        accessibilityValue = summary
    }

    /// Keeps the text below the navigation bar while the green fills the space behind it.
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
        summaryLabel.font = TypographyToken.subheadline
        summaryLabel.textColor = ColorToken.onAccentSecondary
        [youDrewLabel, nameLabel, summaryLabel].forEach { label in
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpLayout() {
        [youDrewLabel, nameLabel, summaryLabel].forEach { contentStack.addArrangedSubview($0) }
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
