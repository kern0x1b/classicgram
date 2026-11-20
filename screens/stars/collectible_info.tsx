import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", storeName: "text", purchaseDate: "int64", cryptoText: "text", fiatText: "text",
    hasPhoneInfo: "bool", hasUsernameInfo: "bool", hasFragmentUrl: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    storeName: {bridge: "storeName", args: []},
    purchaseDate: {bridge: "purchaseDate", args: []},
    cryptoText: {bridge: "cryptoText", args: []},
    fiatText: {bridge: "fiatText", args: []},
    hasPhoneInfo: {bridge: "hasPhoneInfo", args: []},
    hasUsernameInfo: {bridge: "hasUsernameInfo", args: []},
    hasFragmentUrl: {bridge: "hasFragmentUrl", args: []},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section when={dto.hasPhoneInfo} footer={{key: "CollectibleItemInfo.PhoneText", args: [
      {format: "text", source: dto.screenTitle},
      {format: "text", source: dto.storeName},
      {format: "date", source: dto.purchaseDate, missing: {key: "Error.UnreadableData"}},
      {format: "text", source: dto.cryptoText},
      {format: "text", source: dto.fiatText},
    ]}}>
      <Cell when={dto.hasFragmentUrl} title={{key: "CollectibleItemInfo.ButtonOpenInfo"}} onPress={delegate.learnMore} />
    </Section>
    <Section when={dto.hasUsernameInfo} footer={{key: "CollectibleItemInfo.UsernameText", args: [
      {format: "text", source: dto.screenTitle},
      {format: "text", source: dto.storeName},
      {format: "date", source: dto.purchaseDate, missing: {key: "Error.UnreadableData"}},
      {format: "text", source: dto.cryptoText},
      {format: "text", source: dto.fiatText},
    ]}}>
      <Cell when={dto.hasFragmentUrl} title={{key: "CollectibleItemInfo.ButtonOpenInfo"}} onPress={delegate.learnMore} />
    </Section>
  </Screen>
);
