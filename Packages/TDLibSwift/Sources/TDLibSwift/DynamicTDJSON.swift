import Foundation

public final class DynamicTDJSON: TDLibTransport, @unchecked Sendable {
    public static var defaultLibraryPath: String {
        URL(fileURLWithPath: Bundle.main.bundlePath).appendingPathComponent("Frameworks/libtdjson.dylib").path
    }

    private typealias CreateFunction = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias SendFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> Void
    private typealias ReceiveFunction = @convention(c) (UnsafeMutableRawPointer?, Double) -> UnsafePointer<CChar>?
    private typealias ExecuteFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> UnsafePointer<CChar>?
    private typealias DestroyFunction = @convention(c) (UnsafeMutableRawPointer?) -> Void

    private let client: UnsafeMutableRawPointer
    private let sendFunction: SendFunction
    private let receiveFunction: ReceiveFunction
    private let executeFunction: ExecuteFunction
    private let destroyFunction: DestroyFunction?

    public init(libraryPath: String = DynamicTDJSON.defaultLibraryPath) throws {
        guard let handle = dlopen(libraryPath, RTLD_NOW | RTLD_LOCAL) else {
            let reason = dlerror().map { String(cString: $0) } ?? "unknown error"
            throw TDTransportError.libraryNotLoaded(path: libraryPath, reason: reason)
        }
        guard
            let create = dlsym(handle, "td_json_client_create"),
            let send = dlsym(handle, "td_json_client_send"),
            let receive = dlsym(handle, "td_json_client_receive"),
            let execute = dlsym(handle, "td_json_client_execute")
        else {
            throw TDTransportError.missingSymbol(libraryPath)
        }
        let createFunction = unsafeBitCast(create, to: CreateFunction.self)
        guard let client = createFunction() else {
            throw TDTransportError.clientNotCreated
        }
        self.client = client
        sendFunction = unsafeBitCast(send, to: SendFunction.self)
        receiveFunction = unsafeBitCast(receive, to: ReceiveFunction.self)
        executeFunction = unsafeBitCast(execute, to: ExecuteFunction.self)
        destroyFunction = dlsym(handle, "td_json_client_destroy").map { unsafeBitCast($0, to: DestroyFunction.self) }
    }

    deinit {
        destroyFunction?(client)
    }

    public func send(_ request: String) {
        request.withCString { sendFunction(client, $0) }
    }

    public func receive(timeout: Double) -> String? {
        receiveFunction(client, timeout).map { String(cString: $0) }
    }

    public func execute(_ request: String) -> String? {
        request.withCString { executeFunction(nil, $0).map { String(cString: $0) } }
    }
}
