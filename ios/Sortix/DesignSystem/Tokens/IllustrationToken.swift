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

    /// The mascot centered on a `mascotBackdrop` circle, as in the empty, error and waiting
    /// states. It is drawn once per appearance, and both drawings share a `UIImageAsset`, so an
    /// image view switches between them when dark mode changes.
    @MainActor
    func imageOnBackdrop(_ backdrop: UIColor) -> UIImage {
        let canvas = CGRect(x: 0, y: 0, width: SizeToken.mascotBackdrop, height: SizeToken.mascotBackdrop)
        let margin = (SizeToken.mascotBackdrop - SizeToken.mascotState) / 2
        let artwork = image
        let artworkFrame = Self.aspectFitFrame(for: artwork.size, in: canvas.insetBy(dx: margin, dy: margin))
        let asset = UIImageAsset()
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let drawing = UIGraphicsImageRenderer(bounds: canvas).image { _ in
                backdrop.resolvedColor(with: traits).setFill()
                UIBezierPath(ovalIn: canvas).fill()
                artwork.draw(in: artworkFrame)
            }
            asset.register(drawing, with: traits)
        }
        return asset.image(with: UITraitCollection.current)
    }

    private static func aspectFitFrame(for size: CGSize, in bounds: CGRect) -> CGRect {
        guard size.width > 0, size.height > 0 else { return bounds }
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        let fitted = CGSize(width: size.width * scale, height: size.height * scale)
        return CGRect(
            x: bounds.midX - fitted.width / 2,
            y: bounds.midY - fitted.height / 2,
            width: fitted.width,
            height: fitted.height
        )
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
