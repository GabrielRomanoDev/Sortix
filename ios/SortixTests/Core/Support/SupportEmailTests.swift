import Foundation
import Testing
@testable import Sortix

struct SupportEmailTests {
    private let report = WishReport(
        groupID: GroupID(rawValue: "group-1"),
        memberName: "Ana & Bia",
        wishDescription: "Livro + caneca = 50%"
    )

    @Test func reportGoesToTheSupportAddress() throws {
        let url = try #require(SupportEmail.reportURL(for: report))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        #expect(components.scheme == "mailto")
        #expect(components.path == SupportEmail.address)
    }

    @Test func reportBodyKeepsSpecialCharactersAndNamesTheGroup() throws {
        let url = try #require(SupportEmail.reportURL(for: report))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let items = components.queryItems ?? []

        #expect(items.map(\.name) == ["subject", "body"])
        let body = try #require(items.last?.value)
        #expect(body.contains("Ana & Bia"))
        #expect(body.contains("Livro + caneca = 50%"))
        #expect(body.contains("group-1"))
    }
}
