/// Everything the share text editor shows (section 5.6a).
struct ShareTemplateState: Equatable {
    var text = ""
    /// The text when the editor opened, to know whether anything changed.
    var savedText = ""
    /// The default text with tokens, offered by "Restaurar texto padrão".
    var defaultText = ""
    /// Such as "{link}". Without it, the link goes at the end of the message.
    var linkToken = ""
    var error: ValidationError?

    var hasChanges: Bool { text != savedText }
    var isSaveEnabled: Bool { hasChanges && !text.isBlank && error == nil }
    var isDefault: Bool { text.trimmed == defaultText }
    var includesLink: Bool { text.contains(linkToken) }
}
