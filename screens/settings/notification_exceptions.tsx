import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {exceptions: {list: "item"}, screenTitle: "text", exceptionsFooter: "text", isLoading: "bool", loadFailedNotice: "bool"},
  item: {chatId: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, exceptionsFooter: {bridge: "exceptionsFooter", args: []}, isLoading: {bridge: "isLoading", args: []}, loadFailedNotice: {bridge: "loadFailedNotice", args: []}},
  list: {items: "exceptions", model: "NSDictionary", access: "dictionary", imports: ["TGNotificationExceptionFields.h"],
    fields: {chatId: {from: "id", via: "TGNotificationExceptionId"}, title: {from: "title", via: "TGNotificationExceptionTitle"}, detail: {from: ["muted", "showPreview", "customSound", "stories"], via: "TGNotificationExceptionDetail"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={dto.exceptionsFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Notifications.ExceptionsLoadFailed"}, failedWhen: dto.loadFailedNotice, empty: {key: "Notifications.ExceptionsNone"}}}
      removeTitle={{key: "Common.Delete"}} onRemove={delegate.removeExceptionAt}>
      <FlatList data={dto.exceptions} keyExtractor="chatId">
        <Cell title={item.title} subtitle={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
