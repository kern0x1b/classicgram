import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {actionTitle: "text", busy: "bool", email: "bool", enteredText: "text", footerText: "text", hasCancel: "bool", hasSkip: "bool", numeric: "bool", placeholder: "text", secure: "bool", skipTitle: "text", stepCaption: "text", stepTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.stepTitle} tableStyle="grouped" fidelity="settings_grouped" rightItem={{title: dto.actionTitle, onPress: delegate.submit, busy: dto.busy}} leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed, visible: dto.hasCancel}}>
    <Section header={dto.stepCaption} footer={dto.footerText}>
      <TextInput value={dto.enteredText} placeholder={dto.placeholder} onChangeText={delegate.setEnteredText} numeric={dto.numeric} secure={dto.secure} email={dto.email} disabled={dto.busy} exact fill focus onSubmit={delegate.submit} />
    </Section>
    <Section when={dto.hasSkip}>
      <Cell title={dto.skipTitle} onPress={delegate.skip} />
    </Section>
  </Screen>
);
