import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {sites: {list: "item"}, headerText: "text", footerText: "text", hasWebsites: "bool"},
  item: {siteId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {headerText: {bridge: "headerText", args: []}, footerText: {bridge: "footerText", args: []}, hasWebsites: {bridge: "hasWebsites", args: []}},
  list: {items: "sites", model: "TGConnectedWebsitesItem", access: "object", imports: ["TGConnectedWebsitesItem.h"],
    fields: {siteId: {from: "siteId"}, title: {from: "titleText"}, subtitle: {from: "detailText"}}},
};

export default (
  <Screen title={{key: "AuthSessions.LoggedInWithTelegram"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={dto.headerText} footer={dto.footerText}
      removeTitle={{key: "AuthSessions.LogOut"}} onRemove={delegate.disconnectSiteAt}>
      <FlatList data={dto.sites} keyExtractor="siteId">
        <Cell title={item.title} subtitle={item.subtitle} detailLines={2} />
      </FlatList>
    </Section>
    <Section when={dto.hasWebsites}>
      <Cell title={{key: "AuthSessions.LogOutApplications"}} destructive={true}
        onPress={{request: {call: delegate.disconnectAll,
          confirm: {title: {key: "AuthSessions.LogOutApplicationsConfirmTitle"}, message: {key: "AuthSessions.LogOutApplicationsConfirmText"}, button: {key: "AuthSessions.LogOutApplications"}},
          onFailure: ["alert"], alert: {key: "AuthSessions.AllWebsitesDisconnectFailed"}}}} />
    </Section>
  </Screen>
);
