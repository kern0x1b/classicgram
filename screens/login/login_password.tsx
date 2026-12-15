import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", notice: "text", password: "text", placeholder: "text", canNext: "bool", busy: "bool", forgotTitle: "text", canForgot: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.title} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Back"}, onPress: delegate.back}}
    rightItem={{title: {key: "Common.Next"}, onPress: delegate.next, enabled: dto.canNext, busy: dto.busy}}>
    <Section headerSlot={{type: "TGLoginNoticeData", factory: "dataWithText:", args: [dto.notice], height: 96}}>
      <TextInput value={dto.password} placeholder={dto.placeholder} onChangeText={delegate.passwordChanged} secure disabled={dto.busy} fill focus onSubmit={delegate.next} />
    </Section>
    <Section>
      <Cell title={dto.forgotTitle} enabled={dto.canForgot} onPress={delegate.forgot} />
    </Section>
  </Screen>
);
