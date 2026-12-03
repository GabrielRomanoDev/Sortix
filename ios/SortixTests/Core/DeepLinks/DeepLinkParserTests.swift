import Foundation
import Testing
@testable import Sortix

/// The table in section 14.6.
struct DeepLinkParserTests {
    private let parser = DeepLinkParser(host: "sortixamigosecreto.com.br")
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_AbCdE"

    private func parse(_ string: String) throws -> DeepLink? {
        parser.parse(try #require(URL(string: string)))
    }

    @Test func participantLinkOpensTheAccess() throws {
        let link = try parse("https://sortixamigosecreto.com.br/g/\(token)")

        #expect(link == .participantAccess(AccessToken(rawValue: token)))
    }

    @Test func trailingSlashIsIgnored() throws {
        let link = try parse("https://sortixamigosecreto.com.br/g/\(token)/")

        #expect(link == .participantAccess(AccessToken(rawValue: token)))
    }

    @Test func queryAndFragmentAreIgnored() throws {
        let link = try parse("https://sortixamigosecreto.com.br/g/\(token)?utm=x#top")

        #expect(link == .participantAccess(AccessToken(rawValue: token)))
    }

    @Test func hostIsCaseInsensitive() throws {
        let link = try parse("https://SORTIXAMIGOSECRETO.com.br/g/\(token)")

        #expect(link == .participantAccess(AccessToken(rawValue: token)))
    }

    @Test func recoveryLinkOpensTheRecovery() throws {
        let link = try parse("https://sortixamigosecreto.com.br/r/\(token)")

        #expect(link == .organizerRecovery(RecoveryToken(rawValue: token)))
    }

    @Test(arguments: [
        "https://sortixamigosecreto.com.br/g/abc",
        "https://sortixamigosecreto.com.br/g/",
        "https://sortixamigosecreto.com.br/r/",
        "https://sortixamigosecreto.com.br/g/AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_AbCdE/extra",
        "https://sortixamigosecreto.com.br/r/AbCdEfGhIjKlMnOpQrStUvWxYz0123456789+_AbCdE"
    ])
    func malformedTokenIsInvalid(url: String) throws {
        #expect(try parse(url) == .invalid)
    }

    @Test func httpIsIgnored() throws {
        #expect(try parse("http://sortixamigosecreto.com.br/g/\(token)") == nil)
    }

    @Test func otherHostIsIgnored() throws {
        #expect(try parse("https://other.com/g/\(token)") == nil)
    }

    @Test(arguments: [
        "https://sortixamigosecreto.com.br/",
        "https://sortixamigosecreto.com.br/suporte",
        "https://sortixamigosecreto.com.br/x/AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_AbCdE"
    ])
    func otherPathsAreIgnored(url: String) throws {
        #expect(try parse(url) == nil)
    }
}
