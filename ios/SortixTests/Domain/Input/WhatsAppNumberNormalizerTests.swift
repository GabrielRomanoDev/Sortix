import Foundation
import Testing
@testable import Sortix

struct WhatsAppNumberNormalizerTests {
    @Test(arguments: [
        ("(11) 98765-4321", "5511987654321"),
        ("11 3456-7890", "551134567890"),
        ("011 98765-4321", "5511987654321"),
        ("0 21 11 98765-4321", "5511987654321"),
        ("55 11 98765-4321", "5511987654321"),
        ("+55 (11) 98765-4321", "5511987654321"),
        ("+351 912 345 678", "351912345678"),
        ("00351 912 345 678", "351912345678")
    ])
    func understandsBrazilianAndInternationalNumbers(phoneNumber: String, expected: String) {
        #expect(WhatsAppNumberNormalizer.normalize(phoneNumber, region: "BR") == expected)
    }

    @Test(arguments: ["", "123", "98765-4321", "+1 23", "abc"])
    func rejectsNumbersThatCannotBeUnderstood(phoneNumber: String) {
        #expect(WhatsAppNumberNormalizer.normalize(phoneNumber, region: "BR") == nil)
    }

    @Test func understandsLocalNumbersOnlyInBrazil() {
        #expect(WhatsAppNumberNormalizer.normalize("(11) 98765-4321", region: "PT") == nil)
        #expect(WhatsAppNumberNormalizer.normalize("+55 11 98765-4321", region: "PT") == "5511987654321")
    }
}

struct WhatsAppLinkBuilderTests {
    @Test func encodesTheMessage() throws {
        let message = "Oi, Ana & Bruno! 1+1: https://sortixamigosecreto.com.br/g/abc?x=1"
        let url = try #require(WhatsAppLinkBuilder.chatLink(number: "5511987654321", message: message))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        #expect(url.host() == "wa.me")
        #expect(url.path() == "/5511987654321")
        #expect(components.queryItems?.count == 1)
        #expect(components.queryItems?.first?.value == message)
        #expect(url.absoluteString.contains("1%2B1"))
    }
}
