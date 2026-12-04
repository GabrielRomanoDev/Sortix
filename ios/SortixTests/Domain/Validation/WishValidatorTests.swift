import Testing
@testable import Sortix

struct WishValidatorTests {
    @Test func descriptionIsRequiredAndLimited() {
        #expect(WishValidator.validateDescription("") == .empty)
        #expect(WishValidator.validateDescription(String(repeating: "a", count: 100)) == nil)
        #expect(WishValidator.validateDescription(String(repeating: "a", count: 101)) == .tooLong(limit: 100))
    }

    @Test func optionalFieldLimits() {
        #expect(WishValidator.validateSize(String(repeating: "a", count: 21)) == .tooLong(limit: 20))
        #expect(WishValidator.validateColor(String(repeating: "a", count: 31)) == .tooLong(limit: 30))
        #expect(WishValidator.validateNotes(String(repeating: "a", count: 281)) == .tooLong(limit: 280))
        #expect(WishValidator.validateSize("") == nil)
    }

    @Test func linkLimitCountsTheNormalizedLink() {
        let base = "https://loja.com/"
        let exactly2000 = base + String(repeating: "a", count: 2_000 - base.count)

        #expect(WishValidator.validateLink(exactly2000) == nil)
        #expect(WishValidator.validateLink(exactly2000 + "a") == .tooLong(limit: 2_000))
        #expect(WishValidator.validateLink("javascript:alert(1)") == .invalidLink)
        #expect(WishValidator.validateLink("   ") == nil)
    }

    @Test func textFieldsRejectOffensiveWords() {
        #expect(WishValidator.validateDescription("Presente de merda") == .offensiveContent)
        #expect(WishValidator.validateSize("porra") == .offensiveContent)
        #expect(WishValidator.validateColor("Cor de babaca") == .offensiveContent)
        #expect(WishValidator.validateNotes("Seu arrombado") == .offensiveContent)
        #expect(!WishValidator.isValid(WishDraft(description: "Livro", notes: "fuck")))
    }

    @Test func tooLongWinsOverOffensive() {
        let text = "merda " + String(repeating: "a", count: 100)
        #expect(WishValidator.validateDescription(text) == .tooLong(limit: 100))
    }

    @Test func descriptionOnlyAndAllFieldsAreValid() {
        #expect(WishValidator.isValid(WishDraft(description: "Livro")))
        #expect(WishValidator.isValid(WishDraft(
            description: "Moletom",
            size: "M",
            color: "Cinza",
            notes: "Sem estampa",
            link: "loja.com/moletom"
        )))
    }
}
