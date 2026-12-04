/// Blocks offensive words in gift suggestions before they are saved (BR-61, App Store guideline 1.2).
///
/// The check is word by word, after lowercasing and removing accents, so "Porra" and "pórra" match
/// but "Corporação" does not. The list must stay identical to `web/js/offensive-words.js`, and the
/// cases in `shared/test-vectors/offensive-content.json` are repeated in the Swift tests.
import Foundation
enum OffensiveContentFilter {
    /// Lowercase and without accents.
    static let blockedWords: Set<String> = [
        // pt-BR
        "arrombada", "arrombado", "babaca", "boceta", "buceta", "caralho", "caralhos", "corno",
        "crl", "cu", "cuzao", "desgracada", "desgracado", "escrota", "escroto", "estuprador",
        "estuprar", "estupro", "fdp", "foda", "fodase", "foder", "fodida", "fodido", "krl", "merda",
        "merdas", "otaria", "otario", "piroca", "porra", "porras", "pqp", "punheta", "puta",
        "putaria", "putas", "puto", "retardada", "retardado", "sapatao", "siririca", "tnc",
        "traveco", "vagabunda", "vagabundo", "viadinho", "viado", "vsf", "xereca", "xoxota",
        // en
        "asshole", "bitch", "cunt", "fag", "faggot", "fuck", "fucker", "fucking", "motherfucker",
        "nigga", "nigger", "retard", "shit", "slut", "whore"
    ]

    static func containsOffensiveWord(_ text: String) -> Bool {
        words(in: text).contains { blockedWords.contains(String($0)) }
    }

    private static func words(in text: String) -> [Substring] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split { !$0.isLetter && !$0.isNumber }
    }
}
