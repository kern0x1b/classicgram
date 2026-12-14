public protocol TDLibTransport: Sendable {
    func send(_ request: String)
    func receive(timeout: Double) -> String?
    func execute(_ request: String) -> String?
}
