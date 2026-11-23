import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {joins: {list: "item"}, headerText: "text", hasMore: "bool"},
  item: {userId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {headerText: {bridge: "headerText", args: []}, hasMore: {bridge: "hasMore", args: []}},
  list: {items: "joins", model: "TDChatInviteLinkMember", access: "object", imports: ["TDChatInviteLinkMember.h", "TGLinkJoinFields.h"],
    fields: {userId: {from: "userId"}, title: {from: "userId", via: "TGLinkJoinName"}, subtitle: {from: "joinedChatDate", via: "TGLinkJoinDate"}}},
};

export default (
  <Screen title={{key: "InviteLink.JoinedListTitle"}} tableStyle="plain" fidelity="settings_grouped">
    <Section header={dto.headerText} hasMore={dto.hasMore} onLoadMore={delegate.loadMore}>
      <FlatList data={dto.joins} keyExtractor="userId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" userId={item.userId} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
