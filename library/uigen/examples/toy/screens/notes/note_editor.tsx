import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {titleText: "text", pinned: "bool", deleteShown: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadNote"}}},
  save: {bridge: "saveNote", args: ["titleText", "pinned"],
    guard: {blankWhen: {text: "titleText", flag: "pinned"}, alert: {key: "NoteEditor.ErrorTitleEmpty"}},
    success: {pop: true, toast: {key: "Toast.NoteSaved"}}, failure: {toast: {key: "Toast.CouldNotSaveNote"}}},
  derived: {deleteShown: {bridge: "deleteRowShownWithTitleText", args: ["titleText"]}},
};

export default (
  <Screen title={{key: "NoteEditor.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload"
    rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={{key: "NoteEditor.Footer"}}>
      <TextInput value={dto.titleText} placeholder={{key: "NoteEditor.TitlePlaceholder"}} onChangeText={delegate.setTitleText} maxLength={96} fill />
    </Section>
    <Section>
      <Cell title={{key: "NoteEditor.Pinned"}} accessory="switch" value={dto.pinned} onValueChange={delegate.setPinned} />
    </Section>
    <Section when={dto.deleteShown}>
      <Cell title={{key: "NoteEditor.Delete"}} destructive onPress={delegate.clearNote} />
    </Section>
  </Screen>
);
