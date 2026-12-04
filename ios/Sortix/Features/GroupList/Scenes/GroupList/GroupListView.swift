import UIKit

/// Root view of the group list: the header with the round add button, the content area and the
/// "Criar novo grupo" button. The content area shows either the list of groups or the state view
/// (loading, empty or error).
final class GroupListView: UIView {
    let addButton: UIButton
    let headerView: ScreenHeaderView
    let stateView = UIContentUnavailableView(configuration: .empty())
    let collectionView: UICollectionView
    let refreshControl = UIRefreshControl()
    let createButton: PrimaryButton

    /// - Parameters:
    ///   - layout: Built by the ViewController, which knows which sections have a header.
    ///   - onCreate: Called by both create buttons. Assign it with `[weak self]`.
    init(layout: UICollectionViewLayout, onCreate: @escaping @MainActor () -> Void) {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        let addButton = UIButton(configuration: .filled())
        self.addButton = addButton
        headerView = ScreenHeaderView(titleFont: TypographyToken.largeTitle, accessoryView: addButton)
        createButton = PrimaryButton(title: "", image: IconToken.add.image, action: onCreate)
        super.init(frame: .zero)
        setUpAddButton(onCreate: onCreate)
        setUpCollectionView()
        setUpLayout()
    }

    /// Shows the list, or the state view in its place.
    func setListHidden(_ isHidden: Bool) {
        collectionView.isHidden = isHidden
        stateView.isHidden = !isHidden
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported; GroupListView is built in code.")
    }

    // MARK: - Setup

    private func setUpAddButton(onCreate: @escaping @MainActor () -> Void) {
        var configuration = UIButton.Configuration.filled()
        configuration.image = IconToken.add.image
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(weight: .semibold)
        configuration.baseBackgroundColor = ColorToken.accent
        configuration.baseForegroundColor = ColorToken.onAccent
        configuration.cornerStyle = .capsule
        addButton.configuration = configuration
        addButton.addAction(UIAction { _ in onCreate() }, for: .primaryActionTriggered)
        NSLayoutConstraint.activate([
            addButton.widthAnchor.constraint(equalToConstant: SizeToken.minimumTouchTarget),
            addButton.heightAnchor.constraint(equalToConstant: SizeToken.minimumTouchTarget)
        ])
    }

    private func setUpCollectionView() {
        collectionView.backgroundColor = ColorToken.background
        collectionView.refreshControl = refreshControl
        collectionView.isHidden = true
    }

    private func setUpLayout() {
        backgroundColor = ColorToken.background
        // `UIContentUnavailableView` keeps the height of its content, so it is centered inside a
        // plain container that takes all the space between the header and the button. Pinning it
        // to that space directly would stretch the header instead.
        let footerView = FooterActionView(button: createButton)
        let stateContainer = UIView()
        stateContainer.addSubviewsForAutoLayout(collectionView, stateView)
        addSubviewsForAutoLayout(headerView, stateContainer, footerView)
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: trailingAnchor),

            stateContainer.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            stateContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
            stateContainer.trailingAnchor.constraint(equalTo: trailingAnchor),
            stateContainer.bottomAnchor.constraint(equalTo: footerView.topAnchor),

            collectionView.topAnchor.constraint(equalTo: stateContainer.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: stateContainer.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: stateContainer.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: stateContainer.bottomAnchor),

            stateView.centerYAnchor.constraint(equalTo: stateContainer.centerYAnchor),
            stateView.leadingAnchor.constraint(equalTo: stateContainer.leadingAnchor),
            stateView.trailingAnchor.constraint(equalTo: stateContainer.trailingAnchor),
            stateView.topAnchor.constraint(greaterThanOrEqualTo: stateContainer.topAnchor),
            stateView.bottomAnchor.constraint(lessThanOrEqualTo: stateContainer.bottomAnchor),

            footerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            footerView.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor)
        ])
    }
}
