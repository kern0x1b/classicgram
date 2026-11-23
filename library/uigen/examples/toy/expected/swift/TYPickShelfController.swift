final class TYPickShelfController: TYTableScreenController {
    private let bridge: TYPickShelfBridge
    private var loaded = false
    private var loadFailed = false
    private var saving = false
    var onPick: ((TYPickShelfItem) -> Void)?

    init(bridge: TYPickShelfBridge) {
        self.bridge = bridge
        weak var controller: TYPickShelfController?
        super.init(builder: { controller!.buildScreen() }, style: .grouped)
        controller = self
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        loadContent()
    }

    func canSave() -> Bool {
        return !saving && loaded && !loadFailed
    }

    private func loadContent() {
        bridge.loadWithCompletion { [weak self] error in
            guard let strongSelf = self else {
                return
            }
            if error != nil {
                strongSelf.loadFailed = true
                strongSelf.refreshScreen()
                TYTableKit.environment().presentToastText(TYStr_Toast_CouldNotLoadShelves(), inView: strongSelf.navigationController?.view)
                return
            }
            strongSelf.loaded = true
            strongSelf.refreshScreen()
        }
    }

    private func buildScreen() -> TYTableScreen {
        let content = bridge.content()
        weak var weakSelf = self
        let screen = TYTableScreen.screen(withTitle: TYStr_Shelf_Title(), copiedText: nil, fidelity: TYTableFidelityMake(.system, .system, .system, .keep, 8, 1, 44))
        let section1 = TYTableSection.section(withIdentifier: "section1", header: nil, footer: nil)
        for item in content.shelves {
            section1.addRow(TYTableRow.valueRow(withIdentifier: "section1_\(item.shelfId)", title: item.title, detail: nil, copyable: false).tapped(with: { weakSelf?.pickItem(item) }).checked(when: item.selected))
        }
        screen.addSection(section1)
        return screen
    }

    private func pickItem(_ item: TYPickShelfItem) {
        let pick = onPick
        navigationController?.popViewController(animated: true)
        pick?(item)
    }
}
