import Foundation

/// The support address published on the website (guideline 1.5) and the emails the app prepares
/// for it.
enum SupportEmail {
    static let address = "sortixamigosecreto@gmail.com"

    /// A `mailto:` link with the subject and the body already filled in, so the person only taps
    /// Send (BR-62). The person sees and can edit everything before sending.
    static func reportURL(for report: WishReport) -> URL? {
        let body = String(localized: .wishReportEmailBody(
            report.memberName,
            report.wishDescription,
            report.groupID.rawValue
        ))
        return mailtoURL(subject: String(localized: .wishReportEmailSubject), body: body)
    }

    /// `URLComponents` leaves `&`, `=` and `+` unescaped in query values, which would cut the text
    /// in mail apps, so the values are escaped here.
    private static func mailtoURL(subject: String, body: String) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+?#")
        guard
            let subject = subject.addingPercentEncoding(withAllowedCharacters: allowed),
            let body = body.addingPercentEncoding(withAllowedCharacters: allowed)
        else {
            return nil
        }
        return URL(string: "mailto:\(address)?subject=\(subject)&body=\(body)")
    }
}
