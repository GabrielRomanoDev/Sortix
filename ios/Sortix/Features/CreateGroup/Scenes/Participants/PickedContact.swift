/// What the contact picker hands back: the name and one phone number, nothing else (BR-12).
struct PickedContact: Equatable {
    let name: String?
    /// The mobile number when the contact has one, otherwise the first number.
    let phoneNumber: String?
}
