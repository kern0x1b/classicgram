protocol TYNoteEditorBridge: AnyObject {
    func content() -> TYNoteEditorContent
    func loadWithCompletion(_ completion: @escaping (Error?) -> Void)
    func saveNote(_ titleText: String, pinned: Bool, completion: @escaping (Error?) -> Void)
    func deleteRowShownWithTitleText(_ titleText: String) -> Bool
    func clearNote()
    func setPinned(_ value: Bool)
    func setTitleText(_ value: String)
}
