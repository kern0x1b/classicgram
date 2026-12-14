enum Naming {
    static let keywords: Set<String> = [
        "Any", "as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer", "deinit",
        "do", "else", "enum", "extension", "fallthrough", "false", "fileprivate", "for", "func", "guard", "if",
        "import", "in", "init", "inout", "internal", "is", "let", "nil", "open", "operator", "private", "protocol",
        "public", "repeat", "rethrows", "return", "self", "Self", "static", "struct", "subscript", "super", "switch",
        "throw", "throws", "true", "try", "typealias", "var", "where", "while",
    ]

    static let shadowedTypeNames: Set<String> = [
        "Any", "Array", "Bool", "Codable", "Data", "Decoder", "Dictionary", "Double", "Encodable", "Encoder",
        "Equatable", "Error", "Hashable", "Int", "Int32", "Int64", "Optional", "Protocol", "Result", "Sendable",
        "Set", "String", "Type",
    ]

    static func typeName(_ tlName: String) -> String {
        let name = tlName.prefix(1).uppercased() + tlName.dropFirst()
        return shadowedTypeNames.contains(name) ? "Td" + name : name
    }

    static func memberName(_ tlName: String) -> String {
        let parts = tlName.split(separator: "_").map { $0.prefix(1).uppercased() + $0.dropFirst() }
        let joined = parts.joined()
        return joined.prefix(1).lowercased() + joined.dropFirst()
    }

    static func escaped(_ identifier: String) -> String {
        keywords.contains(identifier) ? "`\(identifier)`" : identifier
    }
}
