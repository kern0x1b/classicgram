final class TYNoteEditorController: TYTableScreenController {
    private let bridge: TYNoteEditorBridge
    private var loaded = false
    private var loadFailed = false
    private var saving = false

    init(bridge: TYNoteEditorBridge) {
        self.bridge = bridge
        weak var controller: TYNoteEditorController?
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
                TYTableKit.environment().presentToastText(TYStr_Toast_CouldNotLoadNote(), inView: strongSelf.navigationController?.view)
                return
            }
            strongSelf.loaded = true
            strongSelf.refreshScreen()
        }
    }

    private func save() {
        if saving {
            return
        }
        tableView.endEditing(true)
        let content = bridge.content()
        let trimmedTitleText = content.titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitleText.isEmpty && content.pinned {
            TYTableKit.environment().presentAlertText(TYStr_NoteEditor_ErrorTitleEmpty())
            return
        }
        saving = true
        refreshScreen()
        bridge.saveNote(trimmedTitleText, pinned: content.pinned) { [weak self] error in
            guard let strongSelf = self else {
                return
            }
            strongSelf.saving = false
            strongSelf.screen.finishRequest(withSuccess: error == nil, successPolicy: [.pop, .toast], failurePolicy: [.reload, .toast], errorText: (error == nil ? TYStr_Toast_NoteSaved() : TYStr_Toast_CouldNotSaveNote()))
        }
    }

    private func buildScreen() -> TYTableScreen {
        let content = bridge.content()
        let deleteShown = bridge.deleteRowShownWithTitleText(content.titleText)
        weak var weakSelf = self
        let screen = TYTableScreen.screen(withTitle: TYStr_NoteEditor_Title(), copiedText: nil, fidelity: TYTableFidelityMake(.system, .system, .system, .reload, 8, 1, 44))
        let rightBarItem = TYTableBarItem.barItem()
        rightBarItem.title = TYStr_Common_Save()
        rightBarItem.action = { weakSelf?.save() }
        rightBarItem.enabled = canSave()
        rightBarItem.bold = true
        screen.rightBarItems = [rightBarItem]
        let section1 = TYTableSection.section(withIdentifier: "section1", header: nil, footer: TYStr_NoteEditor_Footer())
        section1.addRow(TYTableRow.textRow(withIdentifier: "section1_row1", title: nil, text: content.titleText, placeholder: TYStr_NoteEditor_TitlePlaceholder(), numeric: false, secure: false, changed: { text in weakSelf?.bridge.setTitleText(text) }).limitedToLength(96).fillingRow())
        screen.addSection(section1)
        let section2 = TYTableSection.section(withIdentifier: "section2", header: nil, footer: nil)
        section2.addRow(TYTableRow.switchRow(withIdentifier: "section2_row1", title: TYStr_NoteEditor_Pinned(), on: content.pinned, changed: { on in weakSelf?.bridge.setPinned(on); weakSelf?.refreshScreen() }))
        screen.addSection(section2)
        let section3 = TYTableSection.section(withIdentifier: "section3", header: nil, footer: nil)
        section3.addRow(TYTableRow.destructiveRow(withIdentifier: "section3_row1", title: TYStr_NoteEditor_Delete(), enabled: true, action: { weakSelf?.bridge.clearNote(); weakSelf?.refreshScreen() }))
        if deleteShown { screen.addSection(section3) }
        return screen
    }
}
