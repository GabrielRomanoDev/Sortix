import UIKit

/// A list section header with the uppercase title on the leading side and a short hint on the
/// trailing side, such as "5 PARTICIPANTES" and "Toque para editar". The hint can start with a
/// small symbol, which VoiceOver skips because the text carries the meaning.
@MainActor
final class ListSectionHeaderView: UICollectionReusableView {
    private let titleLabel = UILabel()
    private let detailIconView = UIImageView()
    private let detailLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLabels()
        setUpDetailIcon()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; ListSectionHeaderView is built in code.")
    }

    /// - Parameter detailIcon: Shown before the detail, only when there is a detail.
    func configure(title: String, detail: String?, detailIcon: IconToken? = nil) {
        titleLabel.text = title.uppercased()
        detailLabel.text = detail
        detailLabel.isHidden = detail == nil
        detailIconView.image = detailIcon?.image
        detailIconView.isHidden = detail == nil || detailIcon == nil
    }

    private func setUpLabels() {
        titleLabel.font = TypographyToken.sectionHeader
        titleLabel.textColor = ColorToken.textSecondary
        titleLabel.accessibilityTraits = .header
        detailLabel.font = TypographyToken.footnote
        detailLabel.textColor = ColorToken.textSecondary
        detailLabel.textAlignment = .right
        [titleLabel, detailLabel].forEach { label in
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }
    }

    private func setUpDetailIcon() {
        detailIconView.tintColor = ColorToken.textSecondary
        detailIconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote)
        detailIconView.setContentHuggingPriority(.required, for: .horizontal)
        detailIconView.setContentCompressionResistancePriority(.required, for: .horizontal)
        detailIconView.isHidden = true
    }

    private func setUpLayout() {
        let stack = UIStackView(arrangedSubviews: [titleLabel, detailIconView, detailLabel])
        stack.spacing = SpacingToken.small
        stack.setCustomSpacing(SpacingToken.xSmall, after: detailIconView)
        stack.alignment = .firstBaseline
        addSubviewsForAutoLayout(stack)
        let insets = NSDirectionalEdgeInsets(
            top: SpacingToken.small,
            leading: SpacingToken.xxSmall,
            bottom: SpacingToken.xSmall,
            trailing: SpacingToken.xxSmall
        )
        NSLayoutConstraint.activate(stack.constraintsPinningEdges(to: self, insets: insets))
    }
}
