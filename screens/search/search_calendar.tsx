import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {days: {list: "item"}},
  item: {position: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "days", model: "NSDictionary", access: "dictionary", imports: ["TGSearchCalendarFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGSearchCalendarDayTitle"}, detail: {from: "self", via: "TGSearchCalendarDayDetail"}}},
};

export default (
  <Screen title={{key: "Chat.JumpToDate"}} tableStyle="plain" fidelity="settings_grouped">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, empty: {key: "Conversation.EmptyPlaceholder"}}}>
      <FlatList data={dto.days} keyExtractor="position">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="default" detailLines={1} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
