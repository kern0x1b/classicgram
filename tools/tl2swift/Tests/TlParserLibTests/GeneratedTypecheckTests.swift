import Foundation
import Testing
import TlParserLib

struct GeneratedTypecheckTests {
    private var repositoryRoot: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 {
            url.deleteLastPathComponent()
        }
        return url
    }

    @Test func optionalFieldsFollowTheSchemaWording() throws {
        let tl = """
        //@class Sample @description A sample abstract type

        //@description A sample object
        //@first A value that may be null if none
        //@second Pass null to use the default
        //@third A value that is always present
        sampleObject first:string second:int64 third:Bool = Sample;

        ---functions---

        //@description A sample request
        //@chat_id Chat identifier @unrelated text
        //@limit Can be null to use the default
        sampleRequest chat_id:int53 limit:int32 = Ok;
        """
        let schema = try Parser(text: tl).parse()
        let object = try #require(schema.constructors.first { $0.name == "sampleObject" })
        #expect(object.fields.map(\.isOptional) == [true, true, false])
        let request = try #require(schema.constructors.first { $0.name == "sampleRequest" })
        #expect(request.fields.map(\.isOptional) == [false, true])
        #expect(request.fields.first?.description == "Chat identifier @unrelated text")
    }

    @Test func functionsDeclareTheirResponseType() throws {
        let tl = """
        //@class Sample @description A sample abstract type

        //@description A sample object
        sampleObject = Sample;

        ---functions---

        //@description A sample request
        sampleRequest = Sample;
        """
        let generation = try Generator(schema: Parser(text: tl).parse()).generate()
        let file = try #require(generation.files.first { $0.path == "Functions/SampleRequest.swift" })
        #expect(file.text.contains("extension SampleRequest: TDFunction {\n    public typealias Response = Sample\n}"))
    }

    @Test func pinnedSchemaGeneratesAndTypechecks() throws {
        let schemaURL = repositoryRoot.appendingPathComponent("tdlib/td_api.tl")
        let schema = try Parser(text: String(contentsOf: schemaURL, encoding: .utf8)).parse()
        let output = repositoryRoot.appendingPathComponent("build/generated/tdlib-swift", isDirectory: true)
        let summary = try Generator(schema: schema).write(to: output)
        print(summary)

        let paths = try FileManager.default.subpathsOfDirectory(atPath: output.path)
        let sources = paths
            .filter { $0.hasSuffix(".swift") }
            .map { output.appendingPathComponent($0).path }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = ["swiftc", "-typecheck"] + sources
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        let diagnostics = Pipe()
        process.standardError = diagnostics
        try process.run()
        let log = diagnostics.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        #expect(process.terminationStatus == 0, "\(String(decoding: log, as: UTF8.self))")
    }
}
