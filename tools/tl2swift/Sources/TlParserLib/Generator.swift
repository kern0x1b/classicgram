import Foundation

public struct GeneratedFile: Equatable {
    public let path: String
    public let text: String
}

public struct GenerationSummary: Equatable, CustomStringConvertible {
    public let files: Int
    public let lines: Int
    public let enums: Int
    public let objects: Int
    public let functions: Int
    public let objectFields: Int
    public let optionalObjectFields: Int
    public let functionFields: Int
    public let optionalFunctionFields: Int

    public var description: String {
        """
        files: \(files), lines: \(lines)
        abstract types (enums): \(enums)
        object types: \(objects), fields: \(objectFields), optional: \(optionalObjectFields)
        function types: \(functions), fields: \(functionFields), optional: \(optionalFunctionFields)
        """
    }
}

public struct Generation: Equatable {
    public let files: [GeneratedFile]
    public let summary: GenerationSummary
}

public enum GenerationError: Error, CustomStringConvertible {
    case duplicateName(String)
    case unknownType(String)
    case unsupportedInt64(String)
    case emptyAbstractType(String)
    case ambiguousResultType(String)
    case unexpectedHeader(String)

    public var description: String {
        switch self {
        case .duplicateName(let name): return "two declarations would be named \(name)"
        case .unknownType(let name): return "type \(name) is not declared by the schema"
        case .unsupportedInt64(let name): return "int64 inside \(name) is not supported"
        case .emptyAbstractType(let name): return "abstract type \(name) has no constructors"
        case .ambiguousResultType(let name): return "non-abstract type \(name) has more than one constructor"
        case .unexpectedHeader(let path): return "generated file \(path) does not start with the import header"
        }
    }
}

public struct Generator {
    private let schema: Schema

    public init(schema: Schema) {
        self.schema = schema
    }

    public func generate() throws -> Generation {
        let abstractNames = Set(schema.abstractTypes.map(\.name))
        var variants: [String: [Constructor]] = [:]
        var objects: [Constructor] = []
        var functions: [Constructor] = []
        for constructor in schema.constructors {
            if constructor.isFunction {
                functions.append(constructor)
            } else if abstractNames.contains(constructor.resultType) {
                variants[constructor.resultType, default: []].append(constructor)
            } else {
                objects.append(constructor)
            }
        }

        var objectCounts: [String: Int] = [:]
        for object in objects {
            objectCounts[object.resultType, default: 0] += 1
        }
        if let clash = objectCounts.keys.sorted().first(where: { objectCounts[$0]! > 1 }) {
            throw GenerationError.ambiguousResultType(clash)
        }

        var declared: Set<String> = []
        func declare(_ name: String) throws {
            guard declared.insert(name).inserted else { throw GenerationError.duplicateName(name) }
        }
        for abstract in schema.abstractTypes {
            try declare(Naming.typeName(abstract.name))
        }
        for constructors in variants.values {
            for constructor in constructors where !constructor.fields.isEmpty {
                try declare(Naming.typeName(constructor.name))
            }
        }
        for object in objects {
            try declare(Naming.typeName(object.resultType))
        }
        for function in functions {
            try declare(Naming.typeName(function.name))
        }

        let emitter = Emitter(declared: declared)
        var files: [GeneratedFile] = []
        for abstract in schema.abstractTypes {
            guard let items = variants[abstract.name], !items.isEmpty else {
                throw GenerationError.emptyAbstractType(abstract.name)
            }
            let name = Naming.typeName(abstract.name)
            files.append(GeneratedFile(path: "Types/\(name).swift", text: try emitter.enumFile(name: name, variants: items)))
        }
        for object in objects {
            let name = Naming.typeName(object.resultType)
            files.append(GeneratedFile(
                path: "Types/\(name).swift",
                text: try emitter.structFile(name: name, discriminator: object.name, fields: object.fields)
            ))
        }
        for function in functions {
            let name = Naming.typeName(function.name)
            files.append(GeneratedFile(
                path: "Functions/\(name).swift",
                text: try emitter.functionFile(
                    name: name,
                    discriminator: function.name,
                    fields: function.fields,
                    response: function.resultType
                )
            ))
        }
        files.append(GeneratedFile(path: "Support/TdCoding.swift", text: Emitter.support))
        files.append(GeneratedFile(path: "Support/TdFunction.swift", text: Emitter.functionProtocol))

        let objectVariants = variants.values.flatMap { $0 }
        let objectFields = (objectVariants + objects).flatMap(\.fields)
        let functionFields = functions.flatMap(\.fields)
        let summary = GenerationSummary(
            files: files.count,
            lines: files.reduce(0) { $0 + $1.text.filter { $0 == "\n" }.count },
            enums: schema.abstractTypes.count,
            objects: objectVariants.count + objects.count,
            functions: functions.count,
            objectFields: objectFields.count,
            optionalObjectFields: objectFields.filter(\.isOptional).count,
            functionFields: functionFields.count,
            optionalFunctionFields: functionFields.filter(\.isOptional).count
        )
        return Generation(files: files, summary: summary)
    }

    public func writeSingleFile(to file: URL) throws -> GenerationSummary {
        let generation = try generate()
        let header = "import Foundation\n\n"
        var text = header
        for generated in generation.files {
            guard generated.text.hasPrefix(header) else { throw GenerationError.unexpectedHeader(generated.path) }
            text += String(generated.text.dropFirst(header.count))
        }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: file, atomically: false, encoding: .utf8)
        return generation.summary
    }

    public func write(to directory: URL) throws -> GenerationSummary {
        let generation = try generate()
        let manager = FileManager.default
        if manager.fileExists(atPath: directory.path) {
            try manager.removeItem(at: directory)
        }
        for file in generation.files {
            let url = directory.appendingPathComponent(file.path)
            try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try file.text.write(to: url, atomically: false, encoding: .utf8)
        }
        return generation.summary
    }
}

struct Emitter {
    static let support = """
    import Foundation

    extension KeyedEncodingContainer {
        mutating func encodeInt64(_ value: Int64, forKey key: Key) throws {
            try encode(String(value), forKey: key)
        }

        mutating func encodeInt64IfPresent(_ value: Int64?, forKey key: Key) throws {
            try encodeIfPresent(value.map { String($0) }, forKey: key)
        }

        mutating func encodeInt64Array(_ value: [Int64], forKey key: Key) throws {
            try encode(value.map { String($0) }, forKey: key)
        }

        mutating func encodeInt64ArrayIfPresent(_ value: [Int64]?, forKey key: Key) throws {
            try encodeIfPresent(value.map { array in array.map { String($0) } }, forKey: key)
        }
    }

    extension KeyedDecodingContainer {
        func decodeInt64(forKey key: Key) throws -> Int64 {
            try parseInt64(decode(String.self, forKey: key), forKey: key)
        }

        func decodeInt64IfPresent(forKey key: Key) throws -> Int64? {
            try decodeIfPresent(String.self, forKey: key).map { try parseInt64($0, forKey: key) }
        }

        func decodeInt64Array(forKey key: Key) throws -> [Int64] {
            try decode([String].self, forKey: key).map { try parseInt64($0, forKey: key) }
        }

        func decodeInt64ArrayIfPresent(forKey key: Key) throws -> [Int64]? {
            try decodeIfPresent([String].self, forKey: key).map { array in try array.map { try parseInt64($0, forKey: key) } }
        }

        private func parseInt64(_ text: String, forKey key: Key) throws -> Int64 {
            guard let value = Int64(text) else {
                throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "Expected an int64 written as a string")
            }
            return value
        }
    }

    """

    static let functionProtocol = """
    import Foundation

    public protocol TDFunction: Encodable, Sendable {
        associatedtype Response: Decodable & Sendable
    }

    """

    private struct Property {
        enum Coding {
            case plain
            case int64
            case int64Array
        }

        let tlName: String
        let plainName: String
        let identifier: String
        let valueType: String
        let isOptional: Bool
        let coding: Coding

        var declaredType: String {
            isOptional ? valueType + "?" : valueType
        }
    }

    let declared: Set<String>

    func enumFile(name: String, variants: [Constructor]) throws -> String {
        var w = SourceWriter()
        w.line("import Foundation")
        w.line()
        let payloads = variants.contains { !$0.fields.isEmpty }
        w.open("public \(payloads ? "indirect " : "")enum \(name): Codable, Equatable, Hashable, Sendable {")
        for variant in variants {
            let caseName = Naming.escaped(Naming.memberName(variant.name))
            if variant.fields.isEmpty {
                w.line("case \(caseName)")
            } else {
                w.line("case \(caseName)(\(Naming.typeName(variant.name)))")
            }
        }
        w.line()
        w.open("private enum Kind: String, Codable {")
        for variant in variants {
            w.line("case \(Naming.escaped(Naming.memberName(variant.name)))")
        }
        w.close()
        w.line()
        w.open("private enum CodingKeys: String, CodingKey {")
        w.line("case discriminator = \"@type\"")
        w.close()
        w.line()
        w.open("public init(from decoder: Decoder) throws {")
        w.line("let container = try decoder.container(keyedBy: CodingKeys.self)")
        w.line("let kind = try container.decode(Kind.self, forKey: .discriminator)")
        w.open("switch kind {")
        for variant in variants {
            let caseName = Naming.escaped(Naming.memberName(variant.name))
            w.line("case .\(caseName):")
            w.indent()
            if variant.fields.isEmpty {
                w.line("self = .\(caseName)")
            } else {
                let payload = Naming.typeName(variant.name)
                w.line("let value = try \(payload)(from: decoder)")
                w.line("self = .\(caseName)(value)")
            }
            w.dedent()
        }
        w.close()
        w.close()
        w.line()
        w.open("public func encode(to encoder: Encoder) throws {")
        w.open("switch self {")
        for variant in variants {
            let caseName = Naming.escaped(Naming.memberName(variant.name))
            if variant.fields.isEmpty {
                w.line("case .\(caseName):")
                w.indent()
                w.line("var container = encoder.container(keyedBy: CodingKeys.self)")
                w.line("try container.encode(Kind.\(caseName), forKey: .discriminator)")
                w.dedent()
            } else {
                w.line("case .\(caseName)(let value):")
                w.indent()
                w.line("try value.encode(to: encoder)")
                w.dedent()
            }
        }
        w.close()
        w.close()
        w.close()
        for variant in variants where !variant.fields.isEmpty {
            w.line()
            try structBody(&w, name: Naming.typeName(variant.name), discriminator: variant.name, fields: variant.fields)
        }
        return w.text
    }

    func structFile(name: String, discriminator: String, fields: [Field]) throws -> String {
        var w = SourceWriter()
        w.line("import Foundation")
        w.line()
        try structBody(&w, name: name, discriminator: discriminator, fields: fields)
        return w.text
    }

    func functionFile(name: String, discriminator: String, fields: [Field], response: String) throws -> String {
        let responseName = Naming.typeName(response)
        guard declared.contains(responseName) else { throw GenerationError.unknownType(response) }
        var w = SourceWriter()
        w.line("import Foundation")
        w.line()
        try structBody(&w, name: name, discriminator: discriminator, fields: fields)
        w.line()
        w.open("extension \(name): TDFunction {")
        w.line("public typealias Response = \(responseName)")
        w.close()
        return w.text
    }

    private func structBody(_ w: inout SourceWriter, name: String, discriminator: String, fields: [Field]) throws {
        let properties = try fields.map { try property($0) }
        w.open("public struct \(name): Codable, Equatable, Hashable, Sendable {")
        for property in properties {
            w.line("public let \(property.identifier): \(property.declaredType)")
        }
        if !properties.isEmpty {
            w.line()
        }
        if properties.isEmpty {
            w.line("public init() {}")
        } else {
            w.line("public init(")
            w.indent()
            for (index, property) in properties.enumerated() {
                let separator = index == properties.count - 1 ? "" : ","
                let defaultValue = property.isOptional ? " = nil" : ""
                w.line("\(property.identifier): \(property.declaredType)\(defaultValue)\(separator)")
            }
            w.dedent()
            w.open(") {")
            for property in properties {
                w.line("self.\(property.identifier) = \(property.identifier)")
            }
            w.close()
        }
        w.line()
        w.open("private enum CodingKeys: String, CodingKey {")
        w.line("case discriminator = \"@type\"")
        for property in properties {
            if property.plainName == property.tlName {
                w.line("case \(property.identifier)")
            } else {
                w.line("case \(property.identifier) = \"\(property.tlName)\"")
            }
        }
        w.close()
        w.line()
        w.open("public init(from decoder: Decoder) throws {")
        w.line("let container = try decoder.container(keyedBy: CodingKeys.self)")
        w.line("let discriminator = try container.decode(String.self, forKey: .discriminator)")
        w.open("guard discriminator == \"\(discriminator)\" else {")
        w.line("throw DecodingError.dataCorruptedError(forKey: .discriminator, in: container, debugDescription: \"Unexpected @type\")")
        w.close()
        for property in properties {
            let key = property.identifier
            let value: String
            switch (property.coding, property.isOptional) {
            case (.plain, false): value = "try container.decode(\(property.valueType).self, forKey: .\(key))"
            case (.plain, true): value = "try container.decodeIfPresent(\(property.valueType).self, forKey: .\(key))"
            case (.int64, false): value = "try container.decodeInt64(forKey: .\(key))"
            case (.int64, true): value = "try container.decodeInt64IfPresent(forKey: .\(key))"
            case (.int64Array, false): value = "try container.decodeInt64Array(forKey: .\(key))"
            case (.int64Array, true): value = "try container.decodeInt64ArrayIfPresent(forKey: .\(key))"
            }
            w.line("self.\(key) = \(value)")
        }
        w.close()
        w.line()
        w.open("public func encode(to encoder: Encoder) throws {")
        w.line("var container = encoder.container(keyedBy: CodingKeys.self)")
        w.line("try container.encode(\"\(discriminator)\", forKey: .discriminator)")
        for property in properties {
            let key = property.identifier
            let call: String
            switch (property.coding, property.isOptional) {
            case (.plain, false): call = "try container.encode(\(key), forKey: .\(key))"
            case (.plain, true): call = "try container.encodeIfPresent(\(key), forKey: .\(key))"
            case (.int64, false): call = "try container.encodeInt64(\(key), forKey: .\(key))"
            case (.int64, true): call = "try container.encodeInt64IfPresent(\(key), forKey: .\(key))"
            case (.int64Array, false): call = "try container.encodeInt64Array(\(key), forKey: .\(key))"
            case (.int64Array, true): call = "try container.encodeInt64ArrayIfPresent(\(key), forKey: .\(key))"
            }
            w.line(call)
        }
        w.close()
        w.close()
    }

    private func property(_ field: Field) throws -> Property {
        let coding: Property.Coding
        switch field.type {
        case .int64:
            coding = .int64
        case .vector(.int64):
            coding = .int64Array
        default:
            guard !containsInt64(field.type) else { throw GenerationError.unsupportedInt64(field.name) }
            coding = .plain
        }
        let plainName = Naming.memberName(field.name)
        return Property(
            tlName: field.name,
            plainName: plainName,
            identifier: Naming.escaped(plainName),
            valueType: try swiftType(field.type),
            isOptional: field.isOptional,
            coding: coding
        )
    }

    private func containsInt64(_ type: TlType) -> Bool {
        switch type {
        case .int64: return true
        case .vector(let inner): return containsInt64(inner)
        default: return false
        }
    }

    private func swiftType(_ type: TlType) throws -> String {
        switch type {
        case .bool: return "Bool"
        case .string: return "String"
        case .double: return "Double"
        case .int32: return "Int32"
        case .int53, .int64: return "Int64"
        case .bytes: return "Data"
        case .vector(let inner):
            let element = try swiftType(inner)
            return "[\(element)]"
        case .named(let name):
            let swiftName = Naming.typeName(name)
            guard declared.contains(swiftName) else { throw GenerationError.unknownType(name) }
            return swiftName
        }
    }
}
