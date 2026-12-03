import Foundation

/// Builds the link that opens a WhatsApp chat with the message already typed (BR-60).
///
/// The link contains the personal link: never log it (BR-55).
enum WhatsAppLinkBuilder {
    /// "https://wa.me/5511987654321?text=…"
    static func chatLink(number: String, message: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "wa.me"
        components.path = "/" + number
        components.queryItems = [URLQueryItem(name: "text", value: message)]
        // `URLQueryItem` keeps "+" as it is, which WhatsApp would read as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}
