import UIKit

/// The suggestion form: description, size, color and link in one section, the notes in another.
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
        formView.addArrangedSubview(fieldsSection)
        formView.addArrangedSubview(notesSection)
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
