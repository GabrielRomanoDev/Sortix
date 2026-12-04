import Testing
@testable import Sortix
import Foundation

/// The cases repeat `shared/test-vectors/offensive-content.json`; keep both in sync.
struct OffensiveContentFilterTests {
    @Test(arguments: [
        "Porra",
        "um presente de merda",
        "PUTA que pariu",
        "fóda-se",
        "vai tomar no cu",
        "você é um babaca!",
        "fuck this",
        "seu arrombado..."
    ])
    func findsOffensiveWords(text: String) {
        #expect(OffensiveContentFilter.containsOffensiveWord(text))
    }

    @Test(arguments: [
        "Livro de receitas",
        "Corporação",
        "Computador",
        "Cueca boxer",
        "Escritório",
        "Moletom azul-marinho",
        "Xícara de café",
        "Puzzle 1000 peças",
        ""
    ])
    func allowsOrdinaryText(text: String) {
        #expect(!OffensiveContentFilter.containsOffensiveWord(text))
    }

    @Test func everyBlockedWordIsLowercaseWithoutAccents() {
        for word in OffensiveContentFilter.blockedWords {
            #expect(word == word.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil))
        }
    }
}
