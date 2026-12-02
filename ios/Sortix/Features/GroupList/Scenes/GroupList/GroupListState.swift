enum GroupListState: Equatable {
    case loading
    case empty
    /// At least one of the sections has groups. Empty sections are hidden.
    case loaded(organized: [GroupListItem], participating: [GroupListItem])
    case failed(ServiceError)
}
