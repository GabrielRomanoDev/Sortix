import UIKit

/// SF Symbols used by the app. The raw values are technical names, not user-facing text.
enum IconToken: String, CaseIterable {
    case add = "plus"
    case gift = "gift"
    case edit = "pencil"
    case restriction = "nosign"
    case selectionOff = "circle"
    case selectionOn = "checkmark.circle.fill"
    case trash = "trash"
    case report = "flag"
    case person = "person"
    case participating = "person.2"
    case disclosure = "chevron.right"
    case back = "chevron.backward"
    case contacts = "person.crop.circle"
    case addContact = "person.crop.circle.badge.plus"
    case remove = "xmark"
    case locked = "lock"
    case draw = "shuffle"
    case about = "info.circle"
    case options = "ellipsis.circle"
    case share = "square.and.arrow.up"
    case sendLinks = "paperplane"
    case externalLink = "arrow.up.right"
    case genericError = "exclamationmark.triangle"
    case impossible = "exclamationmark.triangle.fill"
    case privacy = "eye.slash"
    case recoveryLink = "key"
    case shareMessage = "text.bubble"
    case location = "mappin.and.ellipse"
    case calendar = "calendar"
    case giftValue = "banknote"

    /// The symbol image, or `nil` if the symbol does not exist on the running iOS version.
    var image: UIImage? {
        UIImage(systemName: rawValue)
    }
}
