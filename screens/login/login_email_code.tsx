import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", notice: "text", code: "text", placeholder: "text", canNext: "bool", busy: "bool", resendTitle: "text", canResend: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.title} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Back"}, onPress: delegate.back}}
    rightItem={{title: {key: "Common.Next"}, onPress: delegate.next, enabled: dto.canNext, busy: dto.busy}}>
    <Section headerSlot={{type: "TGLoginNoticeData", factory: "dataWithText:", args: [dto.notice], height: 64}}>
      <TextInput value={dto.code} placeholder={dto.placeholder} onChangeText={delegate.codeChanged} numeric disabled={dto.busy} fill focus onSubmit={delegate.next} />
    </Section>
    <Section>
      <Cell title={dto.resendTitle} enabled={dto.canResend} onPress={delegate.resend} />
    </Section>
  </Screen>
);
