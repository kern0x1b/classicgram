import Foundation
import TlParserLib

let arguments = CommandLine.arguments

guard arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: tl2swift <td_api.tl> <output-directory>\n".utf8))
    exit(2)
}

do {
    let text = try String(contentsOfFile: arguments[1], encoding: .utf8)
    let schema = try Parser(text: text).parse()
    let summary = try Generator(schema: schema).write(to: URL(fileURLWithPath: arguments[2], isDirectory: true))
    print(summary)
} catch {
    FileHandle.standardError.write(Data("tl2swift: \(error)\n".utf8))
    exit(1)
}
