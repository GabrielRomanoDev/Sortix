import Testing
import UIKit
@testable import Sortix

@MainActor
struct IconTokenTests {
    @Test(arguments: IconToken.allCases)
    func everyIconIsASymbolInTheAssetCatalog(_ icon: IconToken) {
        #expect(icon.image.isSymbolImage)
    }

    @Test(arguments: IconToken.allCases)
    func everyIconGrowsWithItsPointSize(_ icon: IconToken) {
        let small = icon.image.withConfiguration(UIImage.SymbolConfiguration(pointSize: 12))
        let large = icon.image.withConfiguration(UIImage.SymbolConfiguration(pointSize: 24))
        #expect(large.size.height > small.size.height)
    }
}
