import UIKit

/// The suggestion form: the group's gift value, then description, size, color and link in one
/// section and the notes in another.
final class WishFormView: UIView {
    let formView = FormScrollView()
    let descriptionRow = TextFieldRow(
        title: String(localized: .wishFormDescriptionLabel),
        placeholder: String(localized: .wishFormDescriptionPlaceholder),
        accessibilityLabel: String(localized: .wishFormDescriptionAccessibilityLabel)
    )
    let sizeRow = TextFieldRow(
        title: String(localized: .wishFormSizeLabel),
        placeholder: String(localized: .wishFormSizePlaceholder)
    )
    let colorRow = TextFieldRow(
        title: String(localized: .wishFormColorLabel),
        placeholder: String(localized: .wishFormColorPlaceholder)
    )
    let linkRow = TextFieldRow(
        title: String(localized: .wishFormLinkLabel),
        placeholder: String(localized: .wishFormLinkPlaceholder)
    )
    let notesRow = TextViewRow(
        placeholder: String(localized: .wishFormNotesPlaceholder),
        accessibilityLabel: String(localized: .wishFormNotesLabel)
    )

    private let giftValueItem = IconLabelView(icon: .giftValue)
    /// Holds the gift value in line with the section headers.
    private let giftValueWrapper = UIStackView()
    private let fieldsSection = FormSectionView()
    private let notesSection = FormSectionView(header: String(localized: .wishFormNotesLabel))

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpFields()
        setUpSections()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; WishFormView is built in code.")
    }

    /// - Parameter giftValue: Such as "Até: R$ 200,00". The line is hidden when `nil`.
    func setGiftValue(_ giftValue: String?) {
        giftValueItem.configure(label: String(localized: .groupRulesGiftValue), value: giftValue)
        giftValueWrapper.isHidden = giftValue == nil
    }

    // MARK: - Setup

    private func setUpFields() {
        descriptionRow.textField.autocapitalizationType = .sentences
        sizeRow.textField.autocapitalizationType = .allCharacters
        colorRow.textField.autocapitalizationType = .sentences
        [descriptionRow, sizeRow, colorRow].forEach { $0.textField.returnKeyType = .next }
        linkRow.textField.keyboardType = .URL
        linkRow.textField.autocapitalizationType = .none
        linkRow.textField.autocorrectionType = .no
        linkRow.textField.textContentType = .URL
        linkRow.textField.returnKeyType = .next
    }

    private func setUpSections() {
        fieldsSection.addRow(descriptionRow)
        fieldsSection.addRow(sizeRow)
        fieldsSection.addRow(colorRow)
        fieldsSection.addRow(linkRow)
        notesSection.addRow(notesRow)
        formView.addArrangedSubview(makeTopStack())
        formView.addArrangedSubview(notesSection)
    }

    /// The gift value sits right above the fields card, as a section header does.
    private func makeTopStack() -> UIStackView {
        giftValueWrapper.addArrangedSubview(giftValueItem)
        giftValueWrapper.isLayoutMarginsRelativeArrangement = true
        giftValueWrapper.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 0,
            leading: SpacingToken.xxSmall,
            bottom: 0,
            trailing: SpacingToken.xxSmall
        )
        let stack = UIStackView(arrangedSubviews: [giftValueWrapper, fieldsSection])
        stack.axis = .vertical
        stack.spacing = SpacingToken.xSmall
        return stack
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
