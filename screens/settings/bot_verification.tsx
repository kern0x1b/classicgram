import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {botNameText: "text", emptyText: "text", isChecked: "bool", organizationName: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "BotVerification.ChooseChat"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "BotVerification.ChooseBotInfo"}} untitledHeader={0}>
      <Cell title={{key: "ChatbotSetup.BotSearchPlaceholder"}} accessory="disclosure" detail={dto.botNameText} onPress={delegate.askForBotUsername} />
    </Section>
    <Section when={dto.isChecked} untitledHeader={0} untitledFooter={12}>
      <Cell title={{key: "BotVerification.Verify.Placeholder", args: [{format: "text", source: dto.organizationName}]}} detail={dto.emptyText} />
    </Section>
    <Section when={dto.isChecked} untitledHeader={0} untitledFooter={12}>
      <Cell title={{key: "BotVerification.Verify.Verify"}} onPress={delegate.askForGrantTarget} />
      <Cell title={{key: "BotVerification.Remove.Remove"}} destructive onPress={delegate.askForRevokeTarget} />
    </Section>
  </Screen>
);
