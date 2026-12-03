import Foundation

/// The texts the organizer sends through the share sheet (flow 4.4).
///
/// They contain the personal link: never log them (BR-55).
enum ShareMessageBuilder {
    /// The placeholders of a custom template, localized, such as "{nome}", "{grupo}" and "{link}".
    struct Tokens: Equatable {
        let name: String
        let groupName: String
        let link: String

        init(locale: Locale) {
            name = localized(.shareTemplateTokenName, locale: locale)
            groupName = localized(.shareTemplateTokenGroup, locale: locale)
            link = localized(.shareTemplateTokenLink, locale: locale)
        }
    }

    /// "Oi, Ana! Você está no amigo secreto “Família 2026”. […] Não encaminhe para ninguém: <link>"
    ///
    /// With a `template` from the organizer, its tokens are replaced. A template without the link
    /// token still gets the link, at the end, so a participant never receives a message without it.
    static func participantMessage(
        name: String,
        groupName: String,
        link: URL,
        template: String? = nil,
        locale: Locale
    ) -> String {
        guard let template else {
            return localized(.groupStatusShareMessage(name, groupName, link.absoluteString), locale: locale)
        }
        let tokens = Tokens(locale: locale)
        let hasLinkToken = template.contains(tokens.link)
        let message = template
            .replacing(tokens.link, with: link.absoluteString)
            .replacing(tokens.name, with: name)
            .replacing(tokens.groupName, with: groupName)
        return hasLinkToken ? message : message + "\n\n" + link.absoluteString
    }

    /// The default text with tokens in place of the name, the group and the link, shown when the
    /// organizer starts editing it.
    static func defaultTemplate(locale: Locale) -> String {
        let tokens = Tokens(locale: locale)
        return localized(.groupStatusShareMessage(tokens.name, tokens.groupName, tokens.link), locale: locale)
    }

    /// "Link de recuperação do amigo secreto “Família 2026” no Sortix. […]: <link>"
    static func recoveryMessage(groupName: String, link: URL, locale: Locale) -> String {
        localized(.groupStatusRecoveryShareMessage(groupName, link.absoluteString), locale: locale)
    }
}

private func localized(_ resource: LocalizedStringResource, locale: Locale) -> String {
    var resource = resource
    resource.locale = locale
    return String(localized: resource)
}
