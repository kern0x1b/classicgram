public struct TDLibError: Error, Equatable, Sendable {
    public let code: Int32
    public let message: String

    public init(code: Int32, message: String) {
        self.code = code
        self.message = message
    }

    public init(_ error: TdError) {
        self.init(code: error.code, message: error.message)
    }
}

public enum TDTransportError: Error, Equatable, Sendable {
    case libraryNotLoaded(path: String, reason: String)
    case missingSymbol(String)
    case clientNotCreated
}

public enum TDClientError: Error, Equatable, Sendable {
    case closed
    case malformedRequest
    case noSynchronousResult
}
