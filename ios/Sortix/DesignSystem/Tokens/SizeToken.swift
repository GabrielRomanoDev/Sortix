import CoreGraphics

/// Fixed dimensions of controls and decorations.
///
/// Heights of views that contain text are minimums: use them in `greaterThanOrEqualTo`
/// constraints so the view can grow with Dynamic Type.
enum SizeToken {
    /// Minimum width and height of anything tappable (Human Interface Guidelines).
    static let minimumTouchTarget: CGFloat = 44
    /// Minimum height of `PrimaryButton`.
    static let primaryButtonMinHeight: CGFloat = 54
    /// Minimum height of form rows and text fields.
    static let rowMinHeight: CGFloat = 50
    /// Minimum height of the text area of a `TextViewRow`, about three lines.
    static let textViewMinHeight: CGFloat = 66
    /// Diameter of the initials badge inside a `PersonPillView`.
    static let avatarMini: CGFloat = 20
    /// Diameter of the initials badge in compact lists.
    static let avatarSmall: CGFloat = 32
    /// Diameter of the initials badge in the group status list.
    static let avatarMedium: CGFloat = 36
    /// Width reserved for a small symbol before a text, so texts next to symbols of different
    /// widths line up. Scaled with the text through `UIFontMetrics`.
    static let inlineIconWidth: CGFloat = 22
    /// Side of the rounded square that holds a group's icon.
    static let iconTile: CGFloat = 48
    /// Side of the mascot in empty, error and waiting states.
    static let mascotState: CGFloat = 200
    /// Side of the mascot at the top of a screen, such as "Sorteio feito!".
    static let mascotHeader: CGFloat = 132
    /// Side of the mascot inside a call-to-action card, such as "reveal who you drew".
    static let mascotCard: CGFloat = 96
    /// Side of the mascot inside a notice banner.
    static let mascotBanner: CGFloat = 56
    /// Border of outlined buttons, such as "Enviar" on the group status list.
    static let outlineWidth: CGFloat = 1.5
    /// Thickness of the separator between rows of a `FormSectionView`.
    static let separatorThickness: CGFloat = 0.5
    /// Side of the square buttons next to a text field, such as "pick from contacts".
    static let fieldButton: CGFloat = 50
    /// Minimum height of a person's row on the other participants' list, as in the mockups.
    static let memberRowMinHeight: CGFloat = 64
    /// Side of the rounded square that holds the pencil on the "Suas sugestões de presente" card.
    static let wishIconTile: CGFloat = 40
    /// Height of each segment of the suggestion count bar on the access screen.
    static let wishProgressHeight: CGFloat = 6
    /// Height of each segment of the creation flow progress bar.
    static let progressBarHeight: CGFloat = 4
}
