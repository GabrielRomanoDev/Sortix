import os
import Testing
@testable import Sortix

struct DrawServiceTests {
    private let carla = ParticipantID(rawValue: "carla")
    private let ana = ParticipantID(rawValue: "ana")
    private let bruno = ParticipantID(rawValue: "bruno")

    private var input: DrawInput {
        DrawInput(participantIDs: [carla, ana, bruno], forbiddenGivers: [:])
    }

    private var valid: Assignment {
        Assignment(receiverByGiver: [carla: ana, ana: bruno, bruno: carla])
    }

    /// Ana is drawn twice and Bruno by nobody.
    private var repeatedReceiver: Assignment {
        Assignment(receiverByGiver: [carla: ana, ana: carla, bruno: ana])
    }

    /// Returns the scripted results in order, repeating the last one, and counts the draws.
    private func makeService(
        results: [Result<Assignment, DrawFailure>]
    ) -> (service: DrawService, drawCount: @Sendable () -> Int) {
        let count = OSAllocatedUnfairLock(initialState: 0)
        let service = DrawService(drawOnce: { _ in
            let index = count.withLock { value in
                defer { value += 1 }
                return value
            }
            return results[min(index, results.count - 1)]
        })
        return (service, { count.withLock { $0 } })
    }

    @Test func validResultIsReturnedAtOnce() async {
        let (service, drawCount) = makeService(results: [.success(valid)])

        #expect(await service.draw(input) == .success(valid))
        #expect(drawCount() == 1)
    }

    @Test func wrongResultsAreDrawnAgain() async {
        let (service, drawCount) = makeService(
            results: [.success(repeatedReceiver), .success(repeatedReceiver), .success(valid)]
        )

        #expect(await service.draw(input) == .success(valid))
        #expect(drawCount() == 3)
    }

    @Test func threeWrongResultsGiveUp() async {
        let selfDraw = Assignment(receiverByGiver: [carla: carla, ana: bruno, bruno: ana])
        let (service, drawCount) = makeService(results: [.success(repeatedReceiver), .success(selfDraw)])

        #expect(await service.draw(input) == .failure(.unverifiedResult))
        #expect(drawCount() == DrawService.maxAttempts)
    }

    @Test func impossibleDrawIsNotRepeated() async {
        let (service, drawCount) = makeService(results: [.failure(.onlyMutualPairs)])

        #expect(await service.draw(input) == .failure(.onlyMutualPairs))
        #expect(drawCount() == 1)
    }

    /// Everyone draws someone else, nobody is drawn twice and restrictions hold, on many draws.
    @Test func realEngineResultsAlwaysPassTheCheck() async {
        let people = (1...12).map { ParticipantID(rawValue: "p\($0)") }
        let input = DrawInput(participantIDs: people, forbiddenGivers: [people[0]: [people[1], people[2]]])
        let service = DrawService(engine: DrawEngine())

        for _ in 0..<200 {
            let assignment = try? await service.draw(input).get()
            #expect(assignment.map { AssignmentValidator.isValid($0, for: input) } == true)
            #expect(Set(assignment?.receiverByGiver.values.map { $0 } ?? []) == Set(people))
        }
    }
}
