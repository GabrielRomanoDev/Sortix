import UIKit

/// A small symbol shown before a footnote text. Every symbol takes the same width and is centered
/// in it, so texts next to different symbols start at the same position.
@MainActor
final class InlineIconView: UIImageView {
    init(icon: IconToken? = nil) {
        super.init(frame: .zero)
        image = icon?.image
        setUpAppearance()
        setUpPriorities()
        setUpTextSizeUpdates()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; InlineIconView is built in code.")
    }

    override var intrinsicContentSize: CGSize {
        let width = UIFontMetrics(forTextStyle: .footnote)
            .scaledValue(for: SizeToken.inlineIconWidth, compatibleWith: traitCollection)
        return CGSize(width: width, height: super.intrinsicContentSize.height)
    }

    private func setUpAppearance() {
        contentMode = .center
        tintColor = ColorToken.textSecondary
        preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote)
    }

    private func setUpPriorities() {
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setUpTextSizeUpdates() {
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: InlineIconView, _) in
            view.invalidateIntrinsicContentSize()
        }
    }
}
