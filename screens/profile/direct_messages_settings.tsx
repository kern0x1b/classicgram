import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {hasDetailSection: "bool", hasTopicsChat: "bool", isEnabled: "bool", priceFooterText: "text", priceRowDetailText: "text", screenTitle: "text", starCountText: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_leading_lines">
    <Section>
      <Cell title={{key: "DirectMessages.Accept"}} accessory="switch" value={dto.isEnabled} onValueChange={delegate.setEnabled} />
    </Section>
    <Section footer={dto.priceFooterText} when={dto.hasDetailSection}>
      <Cell title={{key: "GroupInfo.Permissions.ChargeForMessages"}} accessory="disclosure" detail={dto.priceRowDetailText} onPress={{request: {call: delegate.setStarCount, prompt: {title: {key: "ChannelMessages.PriceSectionTitle"}, message: dto.priceFooterText, button: {key: "Conversation.LinkDialogSave"}, keyboard: "number", initial: dto.starCountText}}}} />
      <Cell title={{key: "DirectMessages.OpenDirectMessages"}} accessory="disclosure" onPress={delegate.openTopics} when={dto.hasTopicsChat} />
    </Section>
  </Screen>
);
