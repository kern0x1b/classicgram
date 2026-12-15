import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", firstName: "text", firstNamePlaceholder: "text", lastName: "text", lastNamePlaceholder: "text", canDone: "bool", busy: "bool", doneTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.title} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Back"}, onPress: delegate.back}}
    rightItem={{title: dto.doneTitle, onPress: delegate.done, enabled: dto.canDone, busy: dto.busy}}>
    <Section>
      <TextInput value={dto.firstName} placeholder={dto.firstNamePlaceholder} onChangeText={delegate.firstNameChanged} maxLength={30} capitalization="words" textStyle="bold15" returns="next" disabled={dto.busy} fill focus />
      <TextInput value={dto.lastName} placeholder={dto.lastNamePlaceholder} onChangeText={delegate.lastNameChanged} maxLength={30} capitalization="words" textStyle="bold15" returns="done" onSubmit={delegate.done} disabled={dto.busy} fill />
    </Section>
  </Screen>
);
