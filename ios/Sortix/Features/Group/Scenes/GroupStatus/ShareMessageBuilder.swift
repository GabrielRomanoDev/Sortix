import Foundation

/// The texts the organizer sends through the share sheet (flow 4.4).
///
/// They contain the personal link: never log them (BR-55).
enum ShareMessageBuilder {
    /// "Oi, Ana! Você está no amigo secreto “Família 2026”. […] Não encaminhe para ninguém: <link>"
    static func participantMessage(name: String, groupName: String, link: URL, locale: Locale) -> String {
        var resource = LocalizedStringResource.groupStatusShareMessage(name, groupName, link.absoluteString)
        resource.locale = locale
        return String(localized: resource)
    }

    /// "Link de recuperação do amigo secreto “Família 2026” no Sortix. […]: <link>"
    static func recoveryMessage(groupName: String, link: URL, locale: Locale) -> String {
        var resource = LocalizedStringResource.groupStatusRecoveryShareMessage(groupName, link.absoluteString)
        resource.locale = locale
        return String(localized: resource)
    }
}
