import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, InstantBlock } from "uigen";

export const contract: ScreenContract = {
  content: {title: "text", isLoading: "bool", blocks: {list: "item"}},
  item: {identifier: "text", height: "int", view: "object", photo: "object", source: "object"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "blocks", model: "TGInstantViewPageRow", access: "object", imports: ["TGInstantViewPageRow.h"],
    fields: {
      identifier: {from: "identifier"}, height: {from: "height"}, view: {from: "view"},
      photo: {from: "photo"}, source: {from: "source"},
    }},
};

export default (
  <Screen title={dto.title} tableStyle="plain" fidelity="plain_rows">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading}}>
      <FlatList data={dto.blocks} keyExtractor="identifier">
        <InstantBlock view={item.view} photo={item.photo} source={item.source} height={item.height} />
      </FlatList>
    </Section>
  </Screen>
);
