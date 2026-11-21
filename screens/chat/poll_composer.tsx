import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {options: {list: "item"}, questionText: "text", explanationText: "text", anonymous: "bool", multipleAnswers: "bool",
    quizMode: "bool", allowsMultiple: "bool", canSend: "bool", optionsFooter: "text", settingsFooter: "text"},
  item: {position: "int", text: "text", placeholder: "text", checked: "bool", showsCheck: "bool", plain: "bool", canRemove: "bool"},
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
  list: {items: "options", model: "TGPollOptionRow", access: "object", imports: ["TGPollOptionRow.h"],
    fields: {position: {position: true}, text: {from: "text"}, placeholder: {from: "placeholder"}, checked: {from: "checked"},
      showsCheck: {from: "showsCheck"}, plain: {from: "plain"}, canRemove: {from: "canRemove"}}},
};

export default (
  <Screen title={{key: "CreatePoll.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}}
    rightItem={{title: {key: "MediaPicker.Send"}, onPress: delegate.sendPressed, enabled: dto.canSend}}>
    <Section id="question" header={{key: "CreatePoll.TextHeader"}}>
      <TextInput id="question_text" value={dto.questionText} placeholder={{key: "CreatePoll.TextPlaceholder"}}
        onChangeText={delegate.setQuestionText} maxLength={255} returns="next" fill focus />
    </Section>
    <Section id="options" header={{key: "CreatePoll.OptionsTitle"}} footer={dto.optionsFooter}>
      <FlatList data={dto.options} keyExtractor="position">
        <TextInput when={item.showsCheck} value={item.text} placeholder={item.placeholder} maxLength={100} returns="next" fill
          onChangeText={{change: true}} marked={item.checked} onMark={{mark: true}} removable={item.canRemove}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
        <TextInput when={item.plain} value={item.text} placeholder={item.placeholder} maxLength={100} returns="next" fill
          onChangeText={{change: true}} removable={item.canRemove}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section id="settings" header={{key: "CreatePoll.SettingsTitle"}} footer={dto.settingsFooter}>
      <Cell id="anonymous" title={{key: "CreatePoll.Anonymous"}} accessory="switch" value={dto.anonymous} onValueChange={delegate.setAnonymous} />
      <Cell id="multiple" when={dto.allowsMultiple} title={{key: "CreatePoll.MultiAnswer"}} accessory="switch" value={dto.multipleAnswers} onValueChange={delegate.setMultipleAnswers} />
      <Cell id="quiz" title={{key: "CreatePoll.Quiz"}} accessory="switch" value={dto.quizMode} onValueChange={delegate.setQuizMode} />
    </Section>
    <Section id="explanation" when={dto.quizMode} header={{key: "CreatePoll.ExplanationHeader"}} footer={{key: "CreatePoll.ExplanationInfo"}}>
      <TextInput id="explanation_text" value={dto.explanationText} placeholder={{key: "CreatePoll.Explanation"}}
        onChangeText={delegate.setExplanationText} maxLength={200} returns="done" fill />
    </Section>
  </Screen>
);
