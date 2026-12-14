import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    infoRows: {list: "item"},
    canAcceptCalls: "bool",
    canAcceptSecrets: "bool",
    isOtherDevice: "bool",
    isUnconfirmed: "bool",
    unconfirmedFooter: "text"
  },
  item: {identifier: "text", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    canAcceptCalls: {bridge: "canAcceptCalls", args: []},
    canAcceptSecrets: {bridge: "canAcceptSecrets", args: []},
    isOtherDevice: {bridge: "isOtherDevice", args: []},
    isUnconfirmed: {bridge: "isUnconfirmed", args: []},
    unconfirmedFooter: {bridge: "unconfirmedFooter", args: []}
  },
  list: {items: "infoRows", model: "NSDictionary", access: "dictionary", imports: ["TGSessionDetailFields.h"],
    fields: {identifier: {from: "identifier", via: "TGSessionDetailIdentifier"}, title: {from: "self", via: "TGSessionDetailTitle"}, detail: {from: "self", via: "TGSessionDetailDetail"}}},
};

export default (
  <Screen title={{key: "AuthSessions.SessionDetailTitle"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section untitledHeader={14}>
      <FlatList data={dto.infoRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="regular16" detailLines={1} />
      </FlatList>
    </Section>
    <Section header={{key: "AuthSessions.View.AcceptTitle"}} footer={{key: "AuthSessions.AcceptsFooter"}} when={dto.isOtherDevice}>
      <Cell title={{key: "AuthSessions.View.AcceptIncomingCalls"}} accessory="switch" value={dto.canAcceptCalls} onValueChange={delegate.setAcceptsCalls} />
      <Cell title={{key: "AuthSessions.View.AcceptSecretChats"}} accessory="switch" value={dto.canAcceptSecrets} onValueChange={delegate.setAcceptsSecrets} />
    </Section>
    <Section untitledHeader={14} when={dto.isOtherDevice} footer={dto.unconfirmedFooter}>
      <Cell when={dto.isUnconfirmed} title={{key: "ChatList.SessionReview.PanelConfirm"}} onPress={delegate.confirmSession} />
      <Cell id="terminate_session" title={{key: "AuthSessions.TerminateSession"}} destructive onPress={delegate.confirmTerminate} />
    </Section>
  </Screen>
);
