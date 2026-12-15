import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {prizeTitle: "text", prizeDetail: "text", dateText: "text", onlyNewMembers: "bool", publicWinners: "bool", errorText: "text", launchFailed: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    prizeTitle: {bridge: "prizeTitle", args: []},
    prizeDetail: {bridge: "prizeDetail", args: []},
    dateText: {bridge: "dateText", args: []},
    onlyNewMembers: {bridge: "onlyNewMembers", args: []},
    publicWinners: {bridge: "publicWinners", args: []},
    errorText: {bridge: "errorText", args: []},
    launchFailed: {bridge: "launchFailed", args: []},
  },
};

export default (
  <Screen title={{key: "BoostGift.StartGiveaway"}} tableStyle="grouped" fidelity="settings_leading"
    rightItem={{title: {key: "BoostGift.StartConfirmation.Start"}, onPress: delegate.launchTapped}}>
    <Section header={{key: "Stars.Transaction.Giveaway.Prize"}}>
      <Cell title={dto.prizeTitle} detail={dto.prizeDetail} />
    </Section>
    <Section header={{key: "Chat.Giveaway.Message.DateTitle"}}>
      <Cell title={{key: "Stars.Transaction.Date"}} detail={dto.dateText} accessory="disclosure" onPress={delegate.openDatePicker} />
    </Section>
    <Section footer={{key: "BoostGift.Group.LimitMembersInfo"}}>
      <Cell title={{key: "BoostGift.Group.OnlyNewMembers"}} accessory="switch" value={dto.onlyNewMembers} onValueChange={delegate.setOnlyNewMembers} />
    </Section>
    <Section footer={{key: "BoostGift.WinnersInfo"}}>
      <Cell title={{key: "BoostGift.Winners"}} accessory="switch" value={dto.publicWinners} onValueChange={delegate.setPublicWinners} />
    </Section>
    <Section footer={dto.errorText} footerNegative={dto.launchFailed} />
  </Screen>
);
