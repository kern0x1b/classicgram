import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {reactors: {list: "item"}, reactorsTitle: "text"},
  item: {position: "int64", title: "text", subtitle: "text", userId: "int64", chatId: "int64", isUser: "bool", isChat: "bool", isOther: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {reactorsTitle: {bridge: "reactorsTitle", args: []}},
  list: {items: "reactors", model: "TGReactionReactor", access: "object", imports: ["TGReactionModels.h", "TGPaidReactors.h", "TGPaidReactorFields.h"],
    fields: {position: {position: true}, title: {from: "name", via: "TGPaidReactorName"}, subtitle: {from: "stars", via: "TGPaidReactorsStarText"},
      userId: {from: "senderId", via: "TGPaidReactorUserId"}, chatId: {from: "senderId", via: "TGPaidReactorChatId"},
      isUser: {from: "senderId", via: "TGPaidReactorIsUser"}, isChat: {from: "senderId", via: "TGPaidReactorIsChat"}, isOther: {from: "senderId", via: "TGPaidReactorIsOther"}}},
};

export default (
  <Screen title={dto.reactorsTitle} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.close}}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, empty: {key: "ReactionPicker.NobodyHasReactedYet"}}}>
      <FlatList data={dto.reactors} keyExtractor="position">
        <Cell when={item.isUser} title={item.title} subtitle={item.subtitle} accessory="avatar" userId={item.userId} />
        <Cell when={item.isChat} title={item.title} subtitle={item.subtitle} accessory="avatar" chatId={item.chatId} />
        <Cell when={item.isOther} title={item.title} subtitle={item.subtitle} />
      </FlatList>
    </Section>
  </Screen>
);
