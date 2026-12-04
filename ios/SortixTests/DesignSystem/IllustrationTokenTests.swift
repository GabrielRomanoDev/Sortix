import Testing
import UIKit
@testable import Sortix

@MainActor
struct IllustrationTokenTests {
    @Test(arguments: IllustrationToken.allCases)
    func everyIllustrationIsInTheAssetCatalog(_ illustration: IllustrationToken) {
        #expect(illustration.image.size.width > 0)
    }
}
