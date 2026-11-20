import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    accountRows: {list: "item"}, limitRows: {list: "item"}, featureRows: {list: "item"},
    boostRows: {list: "item"}, giftCodeRows: {list: "item"},
    accountFooter: "text", featuresFooter: "text", boostsFooter: "text",
  },
  item: {rowId: "int64", title: "text", detail: "text", isLoading: "bool", isPlainValue: "bool",
    isActionValue: "bool", isDisabledSubtitle: "bool", isActionSubtitle: "bool", isDisclosure: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    accountFooter: {bridge: "accountFooter", args: []},
    featuresFooter: {bridge: "featuresFooter", args: []},
    boostsFooter: {bridge: "boostsFooter", args: []},
  },
  lists: {
    accountRows: {model: "TGPremiumRow", access: "object", imports: ["TGPremiumRow.h"], fields: {
      rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}, isLoading: {from: "isLoading"},
      isPlainValue: {from: "isPlainValue"}, isActionValue: {from: "isActionValue"},
      isDisabledSubtitle: {from: "isDisabledSubtitle"}, isActionSubtitle: {from: "isActionSubtitle"}, isDisclosure: {from: "isDisclosure"}}},
    limitRows: {model: "TGPremiumRow", access: "object", imports: ["TGPremiumRow.h"], fields: {
      rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}, isLoading: {from: "isLoading"},
      isPlainValue: {from: "isPlainValue"}, isActionValue: {from: "isActionValue"},
      isDisabledSubtitle: {from: "isDisabledSubtitle"}, isActionSubtitle: {from: "isActionSubtitle"}, isDisclosure: {from: "isDisclosure"}}},
    featureRows: {model: "TGPremiumRow", access: "object", imports: ["TGPremiumRow.h"], fields: {
      rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}, isLoading: {from: "isLoading"},
      isPlainValue: {from: "isPlainValue"}, isActionValue: {from: "isActionValue"},
      isDisabledSubtitle: {from: "isDisabledSubtitle"}, isActionSubtitle: {from: "isActionSubtitle"}, isDisclosure: {from: "isDisclosure"}}},
    boostRows: {model: "TGPremiumRow", access: "object", imports: ["TGPremiumRow.h"], fields: {
      rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}, isLoading: {from: "isLoading"},
      isPlainValue: {from: "isPlainValue"}, isActionValue: {from: "isActionValue"},
      isDisabledSubtitle: {from: "isDisabledSubtitle"}, isActionSubtitle: {from: "isActionSubtitle"}, isDisclosure: {from: "isDisclosure"}}},
    giftCodeRows: {model: "TGPremiumRow", access: "object", imports: ["TGPremiumRow.h"], fields: {
      rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}, isLoading: {from: "isLoading"},
      isPlainValue: {from: "isPlainValue"}, isActionValue: {from: "isActionValue"},
      isDisabledSubtitle: {from: "isDisabledSubtitle"}, isActionSubtitle: {from: "isActionSubtitle"}, isDisclosure: {from: "isDisclosure"}}},
  },
};

export default (
  <Screen title={{key: "Settings.Premium"}} tableStyle="grouped" fidelity="settings_leading"
    rightItem={{title: {key: "WebBrowser.Reload"}, onPress: delegate.reloadTapped, bold: false}}>
    <Section header={{key: "Premium.SectionThisAccount"}} footer={dto.accountFooter}>
      <FlatList data={dto.accountRows} keyExtractor="rowId">
        <Cell when={item.isLoading} title={item.title} detail={item.detail} />
        <Cell when={item.isPlainValue} title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section header={{key: "Premium.SectionLimits"}}>
      <FlatList data={dto.limitRows} keyExtractor="rowId">
        <Cell when={item.isLoading} title={item.title} detail={item.detail} />
        <Cell when={item.isActionValue} title={item.title} detail={item.detail} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Premium.SectionFeatures"}} footer={dto.featuresFooter}>
      <FlatList data={dto.featureRows} keyExtractor="rowId">
        <Cell when={item.isLoading} title={item.title} detail={item.detail} />
        <Cell when={item.isDisabledSubtitle} title={item.title} subtitle={item.detail} tone="disabled" />
        <Cell when={item.isActionSubtitle} title={item.title} subtitle={item.detail} onPress={{select: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Premium.SectionBoosts"}} footer={dto.boostsFooter}>
      <FlatList data={dto.boostRows} keyExtractor="rowId">
        <Cell when={item.isLoading} title={item.title} detail={item.detail} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Premium.SectionGiftCode"}} footer={{key: "Premium.PremiumCannotBeBoughtHere"}}>
      <FlatList data={dto.giftCodeRows} keyExtractor="rowId">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
