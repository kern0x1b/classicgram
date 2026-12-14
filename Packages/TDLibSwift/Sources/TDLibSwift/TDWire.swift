import Foundation

enum TDWire {
    struct Envelope: Decodable {
        let type: String
        let extra: String?

        private enum CodingKeys: String, CodingKey {
            case type = "@type"
            case extra = "@extra"
        }
    }

    static func request<F: TDFunction>(_ function: F, extra: String?) throws -> String {
        let body = try JSONEncoder().encode(function)
        guard var object = try JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            throw TDClientError.malformedRequest
        }
        if let extra {
            object["@extra"] = extra
        }
        let data = try JSONSerialization.data(withJSONObject: object)
        return String(decoding: data, as: UTF8.self)
    }

    static func envelope(_ data: Data) throws -> Envelope {
        try JSONDecoder().decode(Envelope.self, from: data)
    }

    static func tdLibError(_ data: Data) throws -> TDLibError {
        TDLibError(try JSONDecoder().decode(TdError.self, from: data))
    }
}
