import Foundation

final class TYShelfItem: TYPickShelfItem {
    let shelfId: String
    let title: String
    let selected: Bool

    init(shelfId: String, title: String, selected: Bool) {
        self.shelfId = shelfId
        self.title = title
        self.selected = selected
    }
}

final class TYPickShelfDelegate: TYPickShelfBridge {
    var shelves: [TYPickShelfItem] = []
    var loadFails = false

    func content() -> TYPickShelfContent {
        let content = TYPickShelfContent()
        content.shelves = shelves
        return content
    }

    func loadWithCompletion(_ completion: @escaping (Error?) -> Void) {
        if loadFails {
            completion(NSError(domain: "TYPickShelfDelegate", code: 1, userInfo: nil))
            return
        }
        completion(nil)
    }
}
