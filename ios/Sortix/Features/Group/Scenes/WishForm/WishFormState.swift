/// Everything the suggestion form shows (section 5.10).
struct WishFormState: Equatable {
    var draft = WishDraft()
    /// The group's gift value, shown above the fields. `nil` when the group has none.
    var giftValue: GiftValueRange?

    var descriptionError: ValidationError?
    var sizeError: ValidationError?
    var colorError: ValidationError?
    var notesError: ValidationError?
    var linkError: ValidationError?

    var isSaveEnabled = false
    /// "Salvar" shows a progress indicator and the fields are disabled.
    var isSaving = false
    /// A write that failed, shown as an alert until it is dismissed. The typed data is kept.
    var saveError: ServiceError?
    /// Something differs from what the form opened with, so closing asks first.
    var hasChanges = false
}
