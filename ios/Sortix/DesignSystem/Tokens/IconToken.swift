import UIKit

/// Icons used by the app, from Lucide. Each one is a custom SF Symbol in the Asset Catalog, made by
/// `scripts/generate-lucide-symbols.sh`, so symbol configurations, tint and Dynamic Type apply to it.
enum IconToken: CaseIterable {
    case add
    case gift
    case edit
    case restriction
    case selectionOff
    case selectionOn
    case trash
    case report
    case person
    case participating
    case disclosure
    case back
    case contacts
    case addContact
    case remove
    case locked
    case draw
    case about
    case options
    case share
    case sendLinks
    case externalLink
    case genericError
    case impossible
    case privacy
    case recoveryLink
    case shareMessage
    case location
    case calendar
    case giftValue

    var image: UIImage {
        UIImage(resource: resource)
    }

    private var resource: ImageResource {
        switch self {
        case .add: .lucidePlus
        case .gift: .lucideGift
        case .edit: .lucidePencil
        case .restriction: .lucideBan
        case .selectionOff: .lucideCircle
        case .selectionOn: .lucideCircleCheckFill
        case .trash: .lucideTrash2
        case .report: .lucideFlag
        case .person: .lucideUser
        case .participating: .lucideUsers
        case .disclosure: .lucideChevronRight
        case .back: .lucideChevronLeft
        case .contacts: .lucideCircleUser
        case .addContact: .lucideUserRoundPlus
        case .remove: .lucideX
        case .locked: .lucideLock
        case .draw: .lucideShuffle
        case .about: .lucideInfo
        case .options: .lucideCircleEllipsis
        case .share: .lucideShare
        case .sendLinks: .lucideSend
        case .externalLink: .lucideArrowUpRight
        case .genericError, .impossible: .lucideTriangleAlert
        case .privacy: .lucideEyeOff
        case .recoveryLink: .lucideKeyRound
        case .shareMessage: .lucideMessageSquareText
        case .location: .lucideMapPin
        case .calendar: .lucideCalendar
        case .giftValue: .lucideTag
        }
    }
}
