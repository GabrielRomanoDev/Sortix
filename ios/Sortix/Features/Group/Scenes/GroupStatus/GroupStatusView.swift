import UIKit

/// Root view of the organizer's status screen: the list, with the header and the participant rows,
/// and the privacy note pinned to the bottom.
final class GroupStatusView: UIView {
    let collectionView: UICollectionView

    private let privacyIconView = UIImageView(image: IconToken.locked.image)
    private let privacyLabel = UILabel()
    private let privacyNote = UIStackView()

    /// - Parameter layout: Built by the ViewController, which owns the header registration.
    init(layout: UICollectionViewLayout) {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: .zero)
        setUpCollectionView()
        setUpPrivacyNote()
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupStatusView is built in code.")
    }

    func setTexts(privacyNote: String) {
        privacyLabel.text = privacyNote
    }

    /// Hides the list and the note while the screen shows a loading, error or lost access state.
    func setContentHidden(_ isHidden: Bool) {
        collectionView.isHidden = isHidden
        privacyNote.isHidden = isHidden
    }

    // MARK: - Setup

    /// Rows do nothing on tap: only their "Enviar", "Reenviar" and "Meu sorteio" buttons act.
    private func setUpCollectionView() {
        collectionView.backgroundColor = ColorToken.background
        collectionView.allowsSelection = false
    }

    private func setUpPrivacyNote() {
        privacyIconView.tintColor = ColorToken.textSecondary
        privacyIconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote)
        privacyIconView.setContentHuggingPriority(.required, for: .horizontal)
        privacyIconView.isAccessibilityElement = false
        privacyLabel.font = TypographyToken.footnote
        privacyLabel.textColor = ColorToken.textSecondary
        privacyLabel.adjustsFontForContentSizeCategory = true
        privacyLabel.numberOfLines = 0
        privacyNote.addArrangedSubview(privacyIconView)
        privacyNote.addArrangedSubview(privacyLabel)
        privacyNote.spacing = SpacingToken.small
        privacyNote.alignment = .top
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        addSubviewsForAutoLayout(collectionView, privacyNote)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: privacyNote.topAnchor, constant: -SpacingToken.small),

            privacyNote.leadingAnchor.constraint(equalTo: leadingAnchor, constant: SpacingToken.large),
            privacyNote.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -SpacingToken.large),
            privacyNote.bottomAnchor.constraint(
                equalTo: safeAreaLayoutGuide.bottomAnchor,
                constant: -SpacingToken.medium
            )
        ])
    }
}
