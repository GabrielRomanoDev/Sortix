import Testing
@testable import Sortix
import Foundation

struct LinkBuilderTests {
    @Test func participantLinkUsesTheGroupRoute() {
        let builder = LinkBuilder(domain: "sortixamigosecreto.com.br")
        let token = AccessToken(rawValue: "bTIOQYiOg")

        let link = builder.participantLink(for: token)

        #expect(link.absoluteString == "https://sortixamigosecreto.com.br/g/bTIOQYiOg")
    }

    @Test func recoveryLinkUsesTheRecoveryRoute() {
        let builder = LinkBuilder(domain: "sortixamigosecreto.com.br")

        let link = builder.recoveryLink(for: RecoveryToken(rawValue: "_LaQVga"))

        #expect(link.absoluteString == "https://sortixamigosecreto.com.br/r/_LaQVga")
    }

    /// base64url uses `-` and `_`, which must reach the link unchanged.
    @Test func base64URLCharactersStayUnchanged() {
        let builder = LinkBuilder(domain: "sortixamigosecreto.com.br")

        let link = builder.participantLink(for: AccessToken(rawValue: "a-b_c"))

        #expect(link.path == "/g/a-b_c")
    }
}
