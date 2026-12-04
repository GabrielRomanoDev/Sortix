/// Why the draw is impossible, ready to display: `DrawFailure` with participant IDs replaced by
/// names, joined in list order with the screen's locale (section 10.5).
enum DrawProblem: Equatable {
    case receiverWithoutGivers(name: String)
    case giverWithoutReceivers(name: String)
    case receiversShareTooFewGivers(receivers: String, givers: String)
    case onlyMutualPairs
    case searchLimitReached
}
