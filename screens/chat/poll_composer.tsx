import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {options: {list: "item"}, questionText: "text", explanationText: "text", anonymous: "bool", multipleAnswers: "bool",
    quizMode: "bool", allowsMultiple: "bool", canSend: "bool", optionsFooter: "text", settingsFooter: "text"},
  item: {position: "int", canRemove: "bool", rowModel: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    questionText: {bridge: "questionText", args: []},
    explanationText: {bridge: "explanationText", args: []},
    anonymous: {bridge: "anonymous", args: []},
    multipleAnswers: {bridge: "multipleAnswers", args: []},
    quizMode: {bridge: "quizMode", args: []},
    allowsMultiple: {bridge: "allowsMultiple", args: []},
    canSend: {bridge: "canSend", args: []},
    optionsFooter: {bridge: "optionsFooter", args: []},
    settingsFooter: {bridge: "settingsFooter", args: []},
  },
  list: {items: "options", model: "TGPollOptionRow", access: "object", imports: ["TGPollOptionRow.h", "TGPollComposerFields.h"],
    fields: {position: {position: true}, canRemove: {from: "self", via: "TGPollComposerCanRemove"},
      rowModel: {from: "self", via: "TGPollComposerOptionModel"}}},
};

export default (
  <Screen title={{key: "CreatePoll.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}}
    rightItem={{title: {key: "MediaPicker.Send"}, onPress: delegate.sendPressed, enabled: dto.canSend}}>
    <Section header={{key: "CreatePoll.TextHeader"}}>
      <TextInput value={dto.questionText} placeholder={{key: "CreatePoll.TextPlaceholder"}}
        onChangeText={delegate.setQuestionText} maxLength={255} returns="next" fill focus />
    </Section>
    <Section header={{key: "CreatePoll.OptionsTitle"}} footer={dto.optionsFooter}>
      <FlatList data={dto.options} keyExtractor="position">
        <Component data={{type: "TGPollOptionRow", factory: "dataWithModel:changed:", args: [item.rowModel]}} height={44}
          onChange={{change: true}} onPress={{select: true}} removable={item.canRemove}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "CreatePoll.SettingsTitle"}} footer={dto.settingsFooter}>
      <Cell title={{key: "CreatePoll.Anonymous"}} accessory="switch" value={dto.anonymous} onValueChange={delegate.setAnonymous} />
      <Cell when={dto.allowsMultiple} title={{key: "CreatePoll.MultiAnswer"}} accessory="switch" value={dto.multipleAnswers} onValueChange={delegate.setMultipleAnswers} />
      <Cell title={{key: "CreatePoll.Quiz"}} accessory="switch" value={dto.quizMode} onValueChange={delegate.setQuizMode} />
    </Section>
    <Section when={dto.quizMode} header={{key: "CreatePoll.ExplanationHeader"}} footer={{key: "CreatePoll.ExplanationInfo"}}>
      <TextInput value={dto.explanationText} placeholder={{key: "CreatePoll.Explanation"}}
        onChangeText={delegate.setExplanationText} maxLength={200} returns="done" fill />
    </Section>
  </Screen>
);
