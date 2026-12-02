import Foundation
import Testing
@testable import Sortix

struct AccessTokenGeneratorTests {
    private let base64URLAlphabet = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    )

    @Test func tokenHas43Base64URLCharactersWithoutPadding() {
        var generator = SeededRandomNumberGenerator(seed: 1)

        let token = AccessTokenGenerator.makeToken(using: &generator)

        #expect(token.count == 43)
        #expect(token.unicodeScalars.allSatisfy(base64URLAlphabet.contains))
        #expect(!token.contains("="))
    }

    @Test func differentSeedsGiveDifferentTokens() {
        var first = SeededRandomNumberGenerator(seed: 1)
        var second = SeededRandomNumberGenerator(seed: 2)

        #expect(AccessTokenGenerator.makeToken(using: &first) != AccessTokenGenerator.makeToken(using: &second))
    }

    @Test func sameSeedGivesTheSameToken() {
        var first = SeededRandomNumberGenerator(seed: 7)
        var second = SeededRandomNumberGenerator(seed: 7)

        #expect(AccessTokenGenerator.makeToken(using: &first) == AccessTokenGenerator.makeToken(using: &second))
    }

    @Test func consecutiveTokensDiffer() {
        var generator = SystemRandomNumberGenerator()

        let tokens = (0..<100).map { _ in AccessTokenGenerator.makeToken(using: &generator) }

        #expect(Set(tokens).count == tokens.count)
    }
}
