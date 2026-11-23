import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    balanceRows: {list: "item"}, transactionRows: {list: "item"}, subscriptionRows: {list: "item"},
    giftRows: {list: "item"}, giftToolRows: {list: "item"}, moreRows: {list: "item"},
    screenTitle: "text", reloadTitle: "text",
    balanceFooter: "text",
    transactionsHeader: "text", transactionsFooter: "text",
    subscriptionsHeader: "text", subscriptionsFooter: "text",
    giftsHeader: "text", giftsFooter: "text",
    giftToolsHeader: "text", giftToolsFooter: "text",
    moreHeader: "text", moreFooter: "text",
  },
  item: {position: "int64", slot: "object", height: "int64", title: "text", itemIndex: "int64", enabled: "bool", disabled: "bool", disclosure: "bool", destructive: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []}, reloadTitle: {bridge: "reloadTitle", args: []},
    balanceFooter: {bridge: "balanceFooter", args: []},
    transactionsHeader: {bridge: "transactionsHeader", args: []}, transactionsFooter: {bridge: "transactionsFooter", args: []},
    subscriptionsHeader: {bridge: "subscriptionsHeader", args: []}, subscriptionsFooter: {bridge: "subscriptionsFooter", args: []},
    giftsHeader: {bridge: "giftsHeader", args: []}, giftsFooter: {bridge: "giftsFooter", args: []},
    giftToolsHeader: {bridge: "giftToolsHeader", args: []}, giftToolsFooter: {bridge: "giftToolsFooter", args: []},
    moreHeader: {bridge: "moreHeader", args: []}, moreFooter: {bridge: "moreFooter", args: []},
  },
  lists: {
    balanceRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
    transactionRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
    subscriptionRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
    giftRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
    giftToolRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
    moreRows: {model: "TGStarsRowModel", access: "object", imports: ["TGStarsRowModel.h", "TGStarsRowData.h"],
      fields: {position: {position: true}, slot: {from: "slot"}, height: {from: "height"}, title: {from: "title"}, itemIndex: {from: "index"}, enabled: {from: "enabled"}, disabled: {from: "disabled"}, disclosure: {from: "disclosure"}, destructive: {from: "destructive"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: dto.reloadTitle, onPress: delegate.reloadTapped, bold: false}}>
    <Section footer={dto.balanceFooter}>
      <FlatList data={dto.balanceRows} keyExtractor="position">
        <Component data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} />
      </FlatList>
    </Section>
    <Section header={dto.transactionsHeader} footer={dto.transactionsFooter}>
      <FlatList data={dto.transactionRows} keyExtractor="position">
        <Component when={item.enabled} data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} onPress={{select: true}} />
        <Component when={item.disabled} data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} />
      </FlatList>
    </Section>
    <Section header={dto.subscriptionsHeader} footer={dto.subscriptionsFooter}>
      <FlatList data={dto.subscriptionRows} keyExtractor="position">
        <Component data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={dto.giftsHeader} footer={dto.giftsFooter}>
      <FlatList data={dto.giftRows} keyExtractor="position">
        <Component when={item.enabled} data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} onPress={{select: true}} />
        <Component when={item.disabled} data={{type: "TGStarsRowData", factory: "dataWithSlot:", args: [item.slot]}} height={item.height} />
      </FlatList>
    </Section>
    <Section header={dto.giftToolsHeader} footer={dto.giftToolsFooter}>
      <FlatList data={dto.giftToolRows} keyExtractor="position">
        <Cell title={item.title} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={dto.moreHeader} footer={dto.moreFooter}>
      <FlatList data={dto.moreRows} keyExtractor="position">
        <Cell when={item.disclosure} title={item.title} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.destructive} title={item.title} destructive onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
