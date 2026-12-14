import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", notice: "text", countryName: "text", countryCode: "text", phone: "text", canNext: "bool", busy: "bool", cancellable: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.title} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancel, visible: dto.cancellable}}
    rightItem={{title: {key: "Common.Next"}, onPress: delegate.next, enabled: dto.canNext, busy: dto.busy}}>
    <Section headerSlot={{type: "TGLoginNoticeData", factory: "dataWithText:", args: [dto.notice], height: 64}}>
      <Cell id="country" title={dto.countryName} accessory="disclosure" onPress={delegate.countryPressed} />
      <TextInput value={dto.countryCode} placeholder={{key: "Login.CountryCode"}} onChangeText={delegate.countryCodeChanged} numeric disabled={dto.busy} />
      <TextInput value={dto.phone} placeholder={{key: "Login.PhonePlaceholder"}} onChangeText={delegate.phoneChanged} numeric disabled={dto.busy} fill focus onSubmit={delegate.next} onBlur={delegate.phoneEditingEnded} />
    </Section>
  </Screen>
);
