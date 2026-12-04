import UIKit

/// Text styles of the app. Every font scales with Dynamic Type through `UIFontMetrics`, so labels
/// with `adjustsFontForContentSizeCategory = true` follow the user's text size.
@MainActor
enum TypographyToken {
    /// 34 pt bold. Title of the group list.
    static var largeTitle: UIFont { scaled(34, .bold, .largeTitle) }
    /// 28 pt bold. Titles of the other screens and of empty and success states.
    static var title: UIFont { scaled(28, .bold, .title1) }
    /// 24 pt bold. Title of empty, error and waiting states, and of centered popups.
    static var stateTitle: UIFont { scaled(24, .bold, .title2) }
    /// 20 pt bold. Title inside a summary card.
    static var cardTitle: UIFont { scaled(20, .bold, .title3) }
    /// 17 pt semibold. Row titles, emphasized values and button titles.
    static var headline: UIFont { scaled(17, .semibold, .headline) }
    /// 17 pt regular. Default text, fields and row labels.
    static var body: UIFont { scaled(17, .regular, .body) }
    /// 16 pt regular. Compact row labels and secondary buttons.
    static var callout: UIFont { scaled(16, .regular, .callout) }
    /// 15 pt regular. Subtitles, banners and supporting paragraphs.
    static var subheadline: UIFont { scaled(15, .regular, .subheadline) }
    /// 14 pt semibold. Compact capsule buttons inside list rows, such as "Enviar".
    static var smallButton: UIFont { scaled(14, .semibold, .subheadline) }
    /// 13 pt regular. Row subtitles, footers and counters.
    static var footnote: UIFont { scaled(13, .regular, .footnote) }
    /// 13 pt semibold. Short emphasized labels, such as the link owner capsule on the reveal card.
    static var footnoteEmphasized: UIFont { scaled(13, .semibold, .footnote) }
    /// 13 pt semibold. Section headers, displayed in uppercase by the caller.
    static var sectionHeader: UIFont { scaled(13, .semibold, .footnote) }
    /// 12 pt semibold. Status badges.
    static var caption: UIFont { scaled(12, .semibold, .caption1) }
    /// 48 pt heavy. Name of the drawn person on the reveal screen.
    static var revealName: UIFont { scaled(48, .heavy, .largeTitle) }

    /// Title font for `UIButton.Configuration`. The font is read again on every configuration
    /// update, so button titles follow a text size change while the app is open.
    static func titleTransformer(
        _ font: @escaping @MainActor () -> UIFont
    ) -> UIConfigurationTextAttributesTransformer {
        UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            // UIKit runs configuration updates on the main thread.
            attributes.font = MainActor.assumeIsolated { font() }
            return attributes
        }
    }

    private static func scaled(_ size: CGFloat, _ weight: UIFont.Weight, _ style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: .systemFont(ofSize: size, weight: weight))
    }
}
