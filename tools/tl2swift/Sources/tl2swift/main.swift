import Foundation
import TlParserLib

let arguments = CommandLine.arguments

guard arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: tl2swift <td_api.tl> <output-directory | output.swift>\n".utf8))
    exit(2)
}

do {
    let text = try String(contentsOfFile: arguments[1], encoding: .utf8)
    let schema = try Parser(text: text).parse()
    let generator = Generator(schema: schema)
    let output = URL(fileURLWithPath: arguments[2])
    let summary = output.pathExtension == "swift"
        ? try generator.writeSingleFile(to: output)
        : try generator.write(to: output)
    print(summary)
} catch {
    FileHandle.standardError.write(Data("tl2swift: \(error)\n".utf8))
    exit(1)
}
