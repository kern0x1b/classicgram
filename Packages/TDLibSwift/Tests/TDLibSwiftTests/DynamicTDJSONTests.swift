import Testing
import TDLibSwift

struct DynamicTDJSONTests {
    @Test func missingLibraryIsReported() {
        #expect(throws: TDTransportError.self) {
            try DynamicTDJSON(libraryPath: "missing/libtdjson.dylib")
        }
    }

    @Test func defaultPathIsTheBundledFrameworkCopy() {
        #expect(DynamicTDJSON.defaultLibraryPath.hasSuffix("/Frameworks/libtdjson.dylib"))
    }
}
