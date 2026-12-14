public struct Parser {
    public enum Failure: Error, CustomStringConvertible {
        case malformedClass(String)
        case malformedConstructor(String)
        case malformedField(String)

        public var description: String {
            switch self {
            case .malformedClass(let line): return "malformed //@class line: \(line)"
            case .malformedConstructor(let line): return "malformed constructor line: \(line)"
            case .malformedField(let token): return "malformed field: \(token)"
            }
        }
    }

    private let text: String

    public init(text: String) {
        self.text = text
    }

    public func parse() throws -> Schema {
        var abstractTypes: [AbstractType] = []
        var constructors: [Constructor] = []
        var isFunction = false
        var doc: [String] = []

        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty {
                doc = []
            } else if line == "---functions---" {
                isFunction = true
                doc = []
            } else if line.hasPrefix("//@class ") {
                abstractTypes.append(try parseClass(line))
                doc = []
            } else if line.hasPrefix("//@") {
                doc.append(String(line.dropFirst(2)))
            } else if line.hasPrefix("//-") {
                if !doc.isEmpty {
                    doc[doc.count - 1] += " " + line.dropFirst(3).trimmingCharacters(in: .whitespaces)
                }
            } else if line.hasPrefix("//") {
                continue
            } else if !doc.isEmpty && line.hasSuffix(";") {
                constructors.append(try parseConstructor(line, doc: doc, isFunction: isFunction))
                doc = []
            } else {
                doc = []
            }
        }
        return Schema(abstractTypes: abstractTypes, constructors: constructors)
    }

    private func parseClass(_ line: String) throws -> AbstractType {
        let tokens = line.split(whereSeparator: \.isWhitespace).map(String.init)
        guard tokens.count > 3, tokens[0] == "//@class", tokens[2] == "@description" else {
            throw Failure.malformedClass(line)
        }
        return AbstractType(name: tokens[1], description: tokens.dropFirst(3).joined(separator: " "))
    }

    private func parseConstructor(_ line: String, doc: [String], isFunction: Bool) throws -> Constructor {
        let tokens = line.dropLast().split(whereSeparator: \.isWhitespace).map(String.init)
        guard let equals = tokens.firstIndex(of: "="), equals == tokens.count - 2, equals >= 1 else {
            throw Failure.malformedConstructor(line)
        }
        let name = tokens[0]
        let resultType = tokens[equals + 1]
        let fieldTokens = tokens[1..<equals]
        let fieldNames = fieldTokens.map { token -> String in
            guard let colon = token.firstIndex(of: ":") else { return token }
            return String(token[..<colon])
        }
        let tags = taggedText(doc.joined(separator: " "), names: Set(fieldNames + ["description"]))
        let fields = try fieldTokens.map { token -> Field in
            guard let colon = token.firstIndex(of: ":") else { throw Failure.malformedField(token) }
            let fieldName = String(token[..<colon])
            let typeText = String(token[token.index(after: colon)...])
            return Field(name: fieldName, type: try parseType(typeText), description: tags[fieldName])
        }
        return Constructor(
            name: name,
            resultType: resultType,
            description: tags["description"] ?? "",
            fields: fields,
            isFunction: isFunction
        )
    }

    private func parseType(_ text: String) throws -> TlType {
        switch text {
        case "Bool": return .bool
        case "string": return .string
        case "double": return .double
        case "int32": return .int32
        case "int53": return .int53
        case "int64": return .int64
        case "bytes": return .bytes
        default:
            if text.hasPrefix("vector<") && text.hasSuffix(">") {
                return .vector(try parseType(String(text.dropFirst(7).dropLast())))
            }
            guard !text.isEmpty, !text.contains("<"), !text.contains(">") else {
                throw Failure.malformedField(text)
            }
            return .named(text)
        }
    }

    private func taggedText(_ text: String, names: Set<String>) -> [String: String] {
        var result: [String: String] = [:]
        var current: String?
        var words: [String] = []
        func flush() {
            if let current {
                result[current] = words.joined(separator: " ")
            }
            words = []
        }
        for word in text.split(whereSeparator: \.isWhitespace).map(String.init) {
            if word.hasPrefix("@"), names.contains(String(word.dropFirst())) {
                flush()
                current = String(word.dropFirst())
            } else if current != nil {
                words.append(word)
            }
        }
        flush()
        return result
    }
}
