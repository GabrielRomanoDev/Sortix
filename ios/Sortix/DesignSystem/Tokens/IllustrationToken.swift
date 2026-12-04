import UIKit

/// Illustrations of the mascot, the gift box character of the screen mockups. Each case is one
/// mood, picked by what the screen is telling the user. The images are decorative: VoiceOver
/// skips them and the texts next to them carry the message.
enum IllustrationToken: CaseIterable {
    /// Arms up among confetti: the draw is done.
    case celebrating
    /// Open and empty box with a question mark: there is nothing here yet.
    case confused
    /// Dizzy, with stars around the bow: something went wrong.
    case dizzy
    /// Smiling and closed: a gift waiting to be opened, on the reveal card.
    case idle
    /// Holding a crossed-out Wi-Fi sign: there is no connection.
    case offline
    /// Asleep next to a clock: waiting for someone else to act.
    case sleeping
    /// Dreaming of a gift: the user has not added suggestions yet.
    case thinking
    /// Thumbs up: everything is fine.
    case thumbsUp

    var image: UIImage {
        UIImage(resource: resource)
    }

    private var resource: ImageResource {
        switch self {
        case .celebrating: .mascotCelebrating
        case .confused: .mascotConfused
        case .dizzy: .mascotDizzy
        case .idle: .mascotIdle
        case .offline: .mascotOffline
        case .sleeping: .mascotSleeping
        case .thinking: .mascotThinking
        case .thumbsUp: .mascotThumbsUp
        }
    }
}
