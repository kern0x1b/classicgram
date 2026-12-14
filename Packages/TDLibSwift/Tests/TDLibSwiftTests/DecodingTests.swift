import Foundation
import Testing
import TDLibSwift

struct DecodingTests {
    @Test func int64FieldsAreJSONStrings() throws {
        let encoded = try JSONEncoder().encode(OptionValueInteger(value: 9_007_199_254_740_993))
        let text = String(decoding: encoded, as: UTF8.self)
        #expect(text.contains("\"value\":\"9007199254740993\""))
        let decoded = try JSONDecoder().decode(OptionValue.self, from: Data(#"{"@type":"optionValueInteger","value":"-42"}"#.utf8))
        #expect(decoded == .optionValueInteger(OptionValueInteger(value: -42)))
    }

    @Test func functionsEncodeTheirTypeName() throws {
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(GetOption(name: "version"))) as? [String: String]
        #expect(object == ["@type": "getOption", "name": "version"])
    }

    @Test func updateKindsDecodeIntoGeneratedCases() throws {
        let option = try JSONDecoder().decode(Update.self, from: Data(#"{"@type":"updateOption","name":"version","value":{"@type":"optionValueString","value":"1.0"}}"#.utf8))
        #expect(option == .updateOption(UpdateOption(name: "version", value: .optionValueString(OptionValueString(value: "1.0")))))
        let connection = try JSONDecoder().decode(Update.self, from: Data(#"{"@type":"updateConnectionState","state":{"@type":"connectionStateReady"}}"#.utf8))
        #expect(connection == .updateConnectionState(UpdateConnectionState(state: .connectionStateReady)))
        let authorization = try JSONDecoder().decode(Update.self, from: Data(#"{"@type":"updateAuthorizationState","authorization_state":{"@type":"authorizationStateReady"}}"#.utf8))
        #expect(authorization == .updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateReady)))
    }

    @Test func unknownAtTypeIsAnError() throws {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Update.self, from: Data(#"{"@type":"updateNoSuchThing"}"#.utf8))
        }
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(OptionValue.self, from: Data(#"{"@type":"optionValueNothing"}"#.utf8))
        }
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(OptionValueString.self, from: Data(#"{"@type":"optionValueInteger","value":"1"}"#.utf8))
        }
    }

    @Test func errorObjectDecodesCodeAndMessage() throws {
        let error = try JSONDecoder().decode(TdError.self, from: Data(#"{"@type":"error","code":400,"message":"Bad Request"}"#.utf8))
        #expect(TDLibError(error) == TDLibError(code: 400, message: "Bad Request"))
    }
}
