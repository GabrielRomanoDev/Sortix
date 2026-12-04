import Testing
import UIKit
@testable import Sortix

@MainActor
struct IllustrationTokenTests {
    @Test(arguments: IllustrationToken.allCases)
    func everyIllustrationIsInTheAssetCatalog(_ illustration: IllustrationToken) {
        #expect(illustration.image.size.width > 0)
    }

    @Test func backdropImageHasTheSizeOfTheCircle() {
        let image = IllustrationToken.idle.imageOnBackdrop(ColorToken.accentSoft)

        #expect(image.size == CGSize(width: SizeToken.mascotBackdrop, height: SizeToken.mascotBackdrop))
    }
}
