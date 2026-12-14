import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {recipients: {list: "item"}, rights: {list: "item"}, botDetail: "text", canSave: "bool", hasBot: "bool", footerText: "text", formFailed: "bool", recipientsFooter: "text", recipientsInvalid: "bool"},
  item: {identifier: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {botDetail: {bridge: "botDetail", args: []}, canSave: {bridge: "canSave", args: []}, hasBot: {bridge: "hasBot", args: []}, footerText: {bridge: "footerText", args: []}, formFailed: {bridge: "formFailed", args: []}, recipientsFooter: {bridge: "recipientsFooter", args: []}, recipientsInvalid: {bridge: "recipientsInvalid", args: []}},
  lists: {
    recipients: {model: "TGBusinessBotToggleModel", access: "object", imports: ["TGBusinessBotToggleModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}}},
    rights: {model: "TGBusinessBotToggleModel", access: "object", imports: ["TGBusinessBotToggleModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}}},
  },
};

export default (
  <Screen title={{key: "ChatbotSetup.TitleItem"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.canSave}}>
    <Section footer={dto.footerText} footerNegative={dto.formFailed}>
      <Cell title={{key: "Business.Bot"}} accessory="disclosure" detail={dto.botDetail} onPress={delegate.askForBotUsername} />
    </Section>
    <Section header={{key: "BusinessMessageSetup.RecipientsSectionHeader"}} footer={dto.recipientsFooter} footerNegative={dto.recipientsInvalid}>
      <FlatList data={dto.recipients} keyExtractor="identifier">
        <Cell title={item.title} accessory="switch" value={item.selected} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "ChatbotSetup.PermissionsSectionHeader"}}>
      <FlatList data={dto.rights} keyExtractor="identifier">
        <Cell title={item.title} titleLines={0} accessory="switch" value={item.selected} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section when={dto.hasBot}>
      <Cell title={{key: "Business.DisconnectBot"}} destructive onPress={delegate.confirmDisconnect} />
    </Section>
  </Screen>
);
