import Foundation

final class TYNoteEditorDelegate: TYNoteEditorBridge {
    var draftTitle = ""
    var draftPinned = false
    var loadFails = false
    var saveFails = false
    var savedTitle = ""
    var savedPinned = false
    var saveCount = 0
    var clearCount = 0

    func content() -> TYNoteEditorContent {
        let content = TYNoteEditorContent()
        content.titleText = draftTitle
        content.pinned = draftPinned
        return content
    }

    func loadWithCompletion(_ completion: @escaping (Error?) -> Void) {
        if loadFails {
            completion(NSError(domain: "TYNoteEditorDelegate", code: 1, userInfo: nil))
            return
        }
        completion(nil)
    }

    func saveNote(_ titleText: String, pinned: Bool, completion: @escaping (Error?) -> Void) {
        saveCount += 1
        if saveFails {
            completion(NSError(domain: "TYNoteEditorDelegate", code: 2, userInfo: nil))
            return
        }
        savedTitle = titleText
        savedPinned = pinned
        draftTitle = titleText
        draftPinned = pinned
        completion(nil)
    }

    func deleteRowShownWithTitleText(_ titleText: String) -> Bool {
        return !titleText.isEmpty
    }

    func clearNote() {
        clearCount += 1
        draftTitle = ""
        draftPinned = false
    }

    func setPinned(_ value: Bool) {
        draftPinned = value
    }

    func setTitleText(_ value: String) {
        draftTitle = value
    }
}
