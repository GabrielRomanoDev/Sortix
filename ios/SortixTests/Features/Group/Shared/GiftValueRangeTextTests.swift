import Testing
@testable import Sortix

struct GiftValueRangeTextTests {
    @Test(arguments: [
        (GiftValueRange.upTo("R$ 200,00"), ["R$ 200,00"]),
        (GiftValueRange.from("R$ 100,00"), ["R$ 100,00"]),
        (GiftValueRange.between(min: "R$ 100,00", max: "R$ 200,00"), ["R$ 100,00", "R$ 200,00"]),
        (GiftValueRange.exactly("R$ 80,00"), ["R$ 80,00"])
    ])
    func inlineTextHasTheAmountsAndDiffersFromTheLabel(giftValue: GiftValueRange, amounts: [String]) {
        #expect(giftValue.inlineText != giftValue.text)
        for amount in amounts {
            #expect(giftValue.inlineText.contains(amount))
        }
    }
}
