/// Why a field or a draft is invalid. ViewControllers turn it into text; tests check the case.
enum ValidationError: Error, Equatable, Sendable {
    case empty
    case tooLong(limit: Int)
    case duplicated
    case outOfRange
    /// A minimum above the maximum it goes with, such as a minimum gift value of R$ 100 with a
    /// maximum of R$ 50 (BR-02).
    case aboveMaximum
    case dateInPast
    case invalidLink
    /// The text has a word from the offensive word list (BR-61).
    case offensiveContent
    /// The organizer is missing from the participants or appears more than once (BR-11).
    case invalidOrganizer
    /// A restriction mentions a participant that does not exist or the participant themselves.
    case invalidRestriction
}
