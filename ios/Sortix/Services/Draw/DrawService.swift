/// Runs `DrawEngine` off the main thread with the system's secure random generator, and checks
/// every result with `AssignmentValidator` before handing it over (BR-61).
struct DrawService: DrawServiceProtocol {
    /// Draws, counting the first one, before giving up on results that fail the check.
    static let maxAttempts = 3

    private let drawOnce: @Sendable (DrawInput) -> Result<Assignment, DrawFailure>

    init(engine: DrawEngine) {
        drawOnce = { input in
            var generator = SystemRandomNumberGenerator()
            return engine.draw(input, using: &generator)
        }
    }

    /// Tests pass an engine that returns wrong results.
    init(drawOnce: @escaping @Sendable (DrawInput) -> Result<Assignment, DrawFailure>) {
        self.drawOnce = drawOnce
    }

    /// An impossible draw is returned at once: drawing again cannot change it. A result that fails
    /// the check is thrown away and drawn again, up to `maxAttempts` times.
    @concurrent
    func draw(_ input: DrawInput) async -> Result<Assignment, DrawFailure> {
        for _ in 1...Self.maxAttempts {
            let result = drawOnce(input)
            guard case .success(let assignment) = result else { return result }
            if AssignmentValidator.isValid(assignment, for: input) {
                return result
            }
        }
        return .failure(.unverifiedResult)
    }
}
