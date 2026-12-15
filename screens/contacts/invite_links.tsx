import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {primary: {list: "item"}, requests: {list: "item"}, links: {list: "item"}, revoked: {list: "item"},
    canManageFlag: "bool", primaryFooter: "text", requestsHeader: "text", requestsFooter: "text", linksFooter: "text",
    hasRequests: "bool", hasLinks: "bool", hasRevokedLinks: "bool"},
  item: {rowId: "text",title: "text", subtitle: "text", image: "object", removeTitle: "text",
    isAction: "bool", isRequest: "bool", isRequestPlain: "bool", isLink: "bool", isLinkPlain: "bool", isDestructive: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    canManageFlag: {bridge: "canManageFlag", args: []},
    primaryFooter: {bridge: "primaryFooter", args: []},
    requestsHeader: {bridge: "requestsHeader", args: []},
    requestsFooter: {bridge: "requestsFooter", args: []},
    linksFooter: {bridge: "linksFooter", args: []},
    hasRequests: {bridge: "hasRequests", args: []},
    hasLinks: {bridge: "hasLinks", args: []},
    hasRevokedLinks: {bridge: "hasRevokedLinks", args: []},
  },
  lists: {
    primary: {model: "NSDictionary", access: "dictionary", imports: ["TGInviteLinksFields.h"],
      fields: {rowId: {from: "self", via: "TGInviteLinksRowKey"}, title: {from: "self", via: "TGInviteLinksRowTitle"}, subtitle: {from: "self", via: "TGInviteLinksRowSubtitle"},
        image: {from: "self", via: "TGInviteLinksRowImage"}, removeTitle: {from: "self", via: "TGInviteLinksRowRemoveTitle"},
        isAction: {from: "self", via: "TGInviteLinksRowIsAction"}, isRequest: {from: "self", via: "TGInviteLinksRowIsRequest"},
        isRequestPlain: {from: "self", via: "TGInviteLinksRowIsRequestPlain"}, isLink: {from: "self", via: "TGInviteLinksRowIsLink"},
        isLinkPlain: {from: "self", via: "TGInviteLinksRowIsLinkPlain"}, isDestructive: {from: "self", via: "TGInviteLinksRowIsDestructive"}}},
    requests: {model: "NSDictionary", access: "dictionary", imports: ["TGInviteLinksFields.h"],
      fields: {rowId: {from: "self", via: "TGInviteLinksRowKey"}, title: {from: "self", via: "TGInviteLinksRowTitle"}, subtitle: {from: "self", via: "TGInviteLinksRowSubtitle"},
        image: {from: "self", via: "TGInviteLinksRowImage"}, removeTitle: {from: "self", via: "TGInviteLinksRowRemoveTitle"},
        isAction: {from: "self", via: "TGInviteLinksRowIsAction"}, isRequest: {from: "self", via: "TGInviteLinksRowIsRequest"},
        isRequestPlain: {from: "self", via: "TGInviteLinksRowIsRequestPlain"}, isLink: {from: "self", via: "TGInviteLinksRowIsLink"},
        isLinkPlain: {from: "self", via: "TGInviteLinksRowIsLinkPlain"}, isDestructive: {from: "self", via: "TGInviteLinksRowIsDestructive"}}},
    links: {model: "NSDictionary", access: "dictionary", imports: ["TGInviteLinksFields.h"],
      fields: {rowId: {from: "self", via: "TGInviteLinksRowKey"}, title: {from: "self", via: "TGInviteLinksRowTitle"}, subtitle: {from: "self", via: "TGInviteLinksRowSubtitle"},
        image: {from: "self", via: "TGInviteLinksRowImage"}, removeTitle: {from: "self", via: "TGInviteLinksRowRemoveTitle"},
        isAction: {from: "self", via: "TGInviteLinksRowIsAction"}, isRequest: {from: "self", via: "TGInviteLinksRowIsRequest"},
        isRequestPlain: {from: "self", via: "TGInviteLinksRowIsRequestPlain"}, isLink: {from: "self", via: "TGInviteLinksRowIsLink"},
        isLinkPlain: {from: "self", via: "TGInviteLinksRowIsLinkPlain"}, isDestructive: {from: "self", via: "TGInviteLinksRowIsDestructive"}}},
    revoked: {model: "NSDictionary", access: "dictionary", imports: ["TGInviteLinksFields.h"],
      fields: {rowId: {from: "self", via: "TGInviteLinksRowKey"}, title: {from: "self", via: "TGInviteLinksRowTitle"}, subtitle: {from: "self", via: "TGInviteLinksRowSubtitle"},
        image: {from: "self", via: "TGInviteLinksRowImage"}, removeTitle: {from: "self", via: "TGInviteLinksRowRemoveTitle"},
        isAction: {from: "self", via: "TGInviteLinksRowIsAction"}, isRequest: {from: "self", via: "TGInviteLinksRowIsRequest"},
        isRequestPlain: {from: "self", via: "TGInviteLinksRowIsRequestPlain"}, isLink: {from: "self", via: "TGInviteLinksRowIsLink"},
        isLinkPlain: {from: "self", via: "TGInviteLinksRowIsLinkPlain"}, isDestructive: {from: "self", via: "TGInviteLinksRowIsDestructive"}}},
  },
};

export default (
  <Screen title={{key: "GroupInfo.InviteLinks"}} tableStyle="grouped" fidelity="settings_leading"
    rightItem={{title: {key: "ChatList.ContextMenuBadgeNew"}, onPress: delegate.createTapped, visible: dto.canManageFlag, bold: false}}>
    <Section id="primary" header={{key: "InviteLink.InviteLink"}} footer={dto.primaryFooter}>
      <FlatList data={dto.primary} keyExtractor="rowId">
        <Cell when={item.isAction} title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="requests" when={dto.hasRequests} header={dto.requestsHeader} footer={dto.requestsFooter}>
      <FlatList data={dto.requests} keyExtractor="rowId">
        <Cell when={item.isRequest} image={item.image} title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
        <Cell when={item.isRequestPlain} image={item.image} title={item.title} subtitle={item.subtitle} />
        <Cell when={item.isAction} title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="links" when={dto.hasLinks} header={{key: "InviteLink.AdditionalLinks"}} footer={dto.linksFooter}>
      <FlatList data={dto.links} keyExtractor="rowId">
        <Cell when={item.isLink} title={item.title} subtitle={item.subtitle} removeTitle={item.removeTitle} onRemove={{remove: true}} onPress={{select: true}} />
        <Cell when={item.isLinkPlain} title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
        <Cell when={item.isAction} title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="revoked" when={dto.hasRevokedLinks} header={{key: "InviteLink.RevokedLinks"}} footer={{key: "InviteLink.RevokedFooter"}}>
      <FlatList data={dto.revoked} keyExtractor="rowId">
        <Cell when={item.isLink} title={item.title} subtitle={item.subtitle} removeTitle={item.removeTitle} onRemove={{remove: true}} onPress={{select: true}} />
        <Cell when={item.isLinkPlain} title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
        <Cell when={item.isDestructive} title={item.title} destructive onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
