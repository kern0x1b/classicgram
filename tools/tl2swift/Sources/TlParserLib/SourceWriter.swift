struct SourceWriter {
    private(set) var text = ""
    private var depth = 0

    mutating func line(_ content: String = "") {
        if content.isEmpty {
            text += "\n"
        } else {
            text += String(repeating: "    ", count: depth) + content + "\n"
        }
    }

    mutating func open(_ header: String) {
        line(header)
        depth += 1
    }

    mutating func close(_ footer: String = "}") {
        depth -= 1
        line(footer)
    }

    mutating func indent() {
        depth += 1
    }

    mutating func dedent() {
        depth -= 1
    }
}
