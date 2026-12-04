import UIKit

/// The share text editor: the text, the token explanation, a notice when the link token is
/// missing and "Restaurar texto padrão".
final class ShareTemplateView: UIView {
    let formView = FormScrollView()
    let textRow = TextViewRow(accessibilityLabel: String(localized: .shareTemplateTitle))
    let linkNotice = NoticeBannerView(style: .warning)
    let restoreButton: PrimaryButton

    private let textSection: FormSectionView

    /// - Parameters:
    ///   - footer: The token explanation, already formatted.
    ///   - onRestore: Called by "Restaurar texto padrão". Assign it with `[weak self]`.
    init(footer: String, onRestore: @escaping @MainActor () -> Void) {
        textSection = FormSectionView(header: String(localized: .shareTemplateSection), footer: footer)
        restoreButton = PrimaryButton(
            title: String(localized: .shareTemplateRestoreDefault),
            style: .outlined,
            action: onRestore
        )
        super.init(frame: .zero)
        setUpSections()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; ShareTemplateView is built in code.")
    }

    // MARK: - Setup

    private func setUpSections() {
        textRow.textView.autocapitalizationType = .sentences
        textSection.addRow(textRow)
        [textSection, linkNotice, restoreButton].forEach { formView.addArrangedSubview($0) }
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        addSubviewsForAutoLayout(formView)
        NSLayoutConstraint.activate([
            formView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            formView.leadingAnchor.constraint(equalTo: leadingAnchor),
            formView.trailingAnchor.constraint(equalTo: trailingAnchor),
            formView.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor)
        ])
    }
}
