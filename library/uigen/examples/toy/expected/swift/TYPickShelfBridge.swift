protocol TYPickShelfItem: AnyObject {
    var shelfId: String { get }
    var title: String { get }
    var selected: Bool { get }
}

protocol TYPickShelfBridge: AnyObject {
    func content() -> TYPickShelfContent
    func loadWithCompletion(_ completion: @escaping (Error?) -> Void)
}
