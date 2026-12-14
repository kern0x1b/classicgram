public indirect enum TlType: Equatable {
    case bool
    case string
    case double
    case int32
    case int53
    case int64
    case bytes
    case vector(TlType)
    case named(String)
}

public struct Field: Equatable {
    public let name: String
    public let type: TlType
    public let description: String?

    public var isOptional: Bool {
        guard let text = description?.lowercased() else { return false }
        return text.contains("may be null") || text.contains("pass null") || text.contains("can be null")
    }
}

public struct AbstractType: Equatable {
    public let name: String
    public let description: String
}

public struct Constructor: Equatable {
    public let name: String
    public let resultType: String
    public let description: String
    public let fields: [Field]
    public let isFunction: Bool
}

public struct Schema: Equatable {
    public let abstractTypes: [AbstractType]
    public let constructors: [Constructor]
}
