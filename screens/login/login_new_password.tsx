import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", notice: "text", value: "text", placeholder: "text", secure: "bool", canNext: "bool", busy: "bool", nextTitle: "text", hasSkip: "bool", skipTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.title} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Back"}, onPress: delegate.back}}
    rightItem={{title: dto.nextTitle, onPress: delegate.next, enabled: dto.canNext, busy: dto.busy}}>
    <Section headerSlot={{type: "TGLoginNoticeData", factory: "dataWithText:", args: [dto.notice], height: 96}}>
      <TextInput value={dto.value} placeholder={dto.placeholder} onChangeText={delegate.valueChanged} secure={dto.secure} disabled={dto.busy} fill focus onSubmit={delegate.next} />
    </Section>
    <Section>
      <Cell title={dto.skipTitle} when={dto.hasSkip} onPress={delegate.skip} />
    </Section>
  </Screen>
);
