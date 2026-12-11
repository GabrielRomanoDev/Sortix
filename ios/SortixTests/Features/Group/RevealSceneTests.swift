import Foundation
import Testing
@testable import Sortix
import UIKit

@MainActor
struct RevealSceneTests {
    private let token = AccessToken(rawValue: "rwObu2GdEBsa046FfMyoaKA1lU6Q8Qh9Wt4P86hynNE")

    private func makeViewModel(
        results: [Result<RevealResult, ServiceError>],
        crashReporter: MockCrashReporter = MockCrashReporter(),
        settingsStore: MockSettingsStore = MockSettingsStore()
    ) -> (RevealViewModel, MockAccessService) {
        let accessService = MockAccessService(revealResults: results)
        let viewModel = RevealViewModel(
            token: token,
            accessService: accessService,
            crashReporter: crashReporter,
            settingsStore: settingsStore,
            locale: Locale(identifier: "pt_BR")
        )
        return (viewModel, accessService)
    }

    private func wish(_ description: String, link: String? = nil, secondsAfterStart: TimeInterval = 0) -> Wish {
        Wish(
            id: WishID(rawValue: description),
            description: description,
            size: nil,
            color: nil,
            notes: nil,
            link: link.flatMap(URL.init(string:)),
            createdAt: Date(timeIntervalSince1970: 1_794_315_600 + secondsAfterStart)
        )
    }

    private func result(wishes: [Wish] = [], rules: GroupRules = GroupRules()) -> RevealResult {
        RevealResult(groupID: GroupID(rawValue: "group"), receiverName: "Carla", rules: rules, wishes: wishes)
    }

    private func load(_ viewModel: RevealViewModel) async {
        viewModel.viewDidLoad()
        await viewModel.loadingTask?.value
    }

    @Test func sceneIsReleased() {
        expectDeallocation {
            let (viewModel, _) = makeViewModel(results: [.success(result())])
            let viewController = RevealViewController(viewModel: viewModel)
            viewController.loadViewIfNeeded()
            return [viewController, viewModel]
        }
    }

    @Test func showsTheDrawnNameAndTheSuggestions() async {
        let (viewModel, accessService) = makeViewModel(results: [.success(result(wishes: [wish("Moletom")]))])

        await load(viewModel)

        #expect(viewModel.state.phase == .loaded)
        #expect(viewModel.state.receiverName == "Carla")
        #expect(viewModel.state.wishes.map(\.description) == ["Moletom"])
        #expect(accessService.revealedTokens == [token])
    }

    @Test func suggestionsShowTheGiftValueRange() async {
        let upTo = await giftValue(minMinor: nil, maxMinor: 10_000)
        let from = await giftValue(minMinor: 5_000, maxMinor: nil)
        let between = await giftValue(minMinor: 5_000, maxMinor: 10_000)
        let exactly = await giftValue(minMinor: 8_000, maxMinor: 8_000)

        guard case .upTo(let maxValue) = upTo,
              case .from(let minValue) = from,
              case .between = between,
              case .exactly(let exactValue) = exactly else {
            Issue.record("Unexpected gift value cases: \(String(describing: [upTo, from, between, exactly]))")
            return
        }
        #expect(maxValue.contains("100,00"))
        #expect(minValue.contains("50,00"))
        #expect(exactValue.contains("80,00"))
    }

    /// The gift value the reveal shows for a group with only these values.
    private func giftValue(minMinor: Int?, maxMinor: Int?) async -> GiftValueRange? {
        let rules = GroupRules(
            minGiftValue: minMinor.map { Money(amountMinor: $0, currencyCode: "BRL") },
            maxGiftValue: maxMinor.map { Money(amountMinor: $0, currencyCode: "BRL") }
        )
        let (viewModel, _) = makeViewModel(results: [.success(result(rules: rules))])
        await load(viewModel)
        return viewModel.state.giftValue
    }

    @Test func withoutAGiftValueTheSuggestionsShowNone() async {
        let rules = GroupRules(eventDate: CalendarDate(year: 2026, month: 12, day: 20))
        let (viewModel, _) = makeViewModel(results: [.success(result(rules: rules))])

        await load(viewModel)

        #expect(viewModel.state.giftValue == nil)
    }

    @Test func linkShowsTheSiteWithoutWWW() {
        let item = WishItem(wish("Livro", link: "https://www.amazon.com.br/livro/123"))

        #expect(item.linkDomain == "amazon.com.br")
    }

    @Test func tappingTheLinkOpensIt() async {
        let link = "https://www.amazon.com.br/livro/123"
        let (viewModel, _) = makeViewModel(results: [.success(result(wishes: [wish("Livro", link: link)]))])
        await load(viewModel)
        var openedURL: URL?
        viewModel.onNavigation = { navigation in
            if case .openLink(let url) = navigation {
                openedURL = url
            }
        }

        viewModel.didTapLink(of: WishID(rawValue: "Livro"))

        #expect(openedURL?.absoluteString == link)
    }

    @Test func reportingASuggestionNamesTheGroupAndThePerson() async {
        let (viewModel, _) = makeViewModel(results: [.success(result(wishes: [wish("Livro")]))])
        await load(viewModel)
        var report: WishReport?
        viewModel.onNavigation = { navigation in
            if case .reportWish(let sentReport) = navigation {
                report = sentReport
            }
        }

        viewModel.didTapReport(of: WishID(rawValue: "Livro"))

        let expected = WishReport(groupID: GroupID(rawValue: "group"), memberName: "Carla", wishDescription: "Livro")
        #expect(report == expected)
    }

    @Test func refreshReadsAgainAndKeepsTheContentWhenItFails() async {
        let (viewModel, accessService) = makeViewModel(results: [.success(result()), .failure(.network)])
        await load(viewModel)

        viewModel.didPullToRefresh()
        #expect(viewModel.state.isRefreshing)
        await viewModel.loadingTask?.value

        #expect(accessService.revealedTokens.count == 2)
        #expect(viewModel.state.phase == .loaded)
        #expect(!viewModel.state.isRefreshing)
    }

    @Test func goneGroupShowsTheInvalidLinkState() async {
        let (viewModel, _) = makeViewModel(results: [.failure(.linkNotFound)])

        await load(viewModel)

        #expect(viewModel.state.phase == .invalidLink)
    }

    @Test func networkErrorIsNotReported() async {
        let crashReporter = MockCrashReporter()
        let (viewModel, _) = makeViewModel(results: [.failure(.network)], crashReporter: crashReporter)

        await load(viewModel)

        #expect(viewModel.state.phase == .failed(.network))
        #expect(crashReporter.records.isEmpty)
    }

    @Test func unexpectedErrorIsReported() async {
        let crashReporter = MockCrashReporter()
        let (viewModel, _) = makeViewModel(results: [.failure(.unknown)], crashReporter: crashReporter)

        await load(viewModel)

        #expect(crashReporter.records.first?.context["operation"] == "reveal")
    }

    // MARK: - App review (BR-64)

    @Test func firstRevealOnTheDeviceAsksForAReviewOnce() async {
        let settingsStore = MockSettingsStore()
        let (viewModel, _) = makeViewModel(
            results: [.success(result()), .success(result())],
            settingsStore: settingsStore
        )
        var reviewRequests = 0
        viewModel.onNavigation = { navigation in
            if case .requestAppReview = navigation {
                reviewRequests += 1
            }
        }

        await load(viewModel)
        viewModel.didPullToRefresh()
        await viewModel.loadingTask?.value

        #expect(reviewRequests == 1)
        #expect(settingsStore.hasRequestedAppReview)
    }

    @Test func revealDoesNotAskAgainWhenTheDeviceAlreadyAsked() async {
        let settingsStore = MockSettingsStore()
        settingsStore.hasRequestedAppReview = true
        let (viewModel, _) = makeViewModel(results: [.success(result())], settingsStore: settingsStore)
        var askedForReview = false
        viewModel.onNavigation = { navigation in
            if case .requestAppReview = navigation {
                askedForReview = true
            }
        }

        await load(viewModel)

        #expect(!askedForReview)
    }

    @Test func failedRevealDoesNotAskForAReview() async {
        let settingsStore = MockSettingsStore()
        let (viewModel, _) = makeViewModel(results: [.failure(.network)], settingsStore: settingsStore)
        var askedForReview = false
        viewModel.onNavigation = { navigation in
            if case .requestAppReview = navigation {
                askedForReview = true
            }
        }

        await load(viewModel)

        #expect(!askedForReview)
        #expect(!settingsStore.hasRequestedAppReview)
    }
}
