import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {isLoading: "bool", linkRows: {list: "item"}, loadFailed: "bool"},
  item: {linkId: "text", subtitle: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Business.Links"}} tableStyle="plain" fidelity="settings_grouped" rightItem={{title: {key: "Common.Add"}, onPress: delegate.createLink, bold: false}}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Business.LinksLoadFailed"}, failedWhen: dto.loadFailed, empty: {key: "Business.LinksInfo"}}} removeTitle={{key: "Common.Delete"}} onRemove={delegate.deleteLinkAt}>
      <FlatList data={dto.linkRows} keyExtractor="linkId">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="system" detailLines={1} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
