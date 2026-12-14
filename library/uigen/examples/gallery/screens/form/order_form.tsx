import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {name: "text", quantity: "text"},
  save: {bridge: "saveOrder", args: ["name", "quantity"],
    success: {pop: true, toast: {key: "Toast.OrderSaved"}}, failure: {toast: {key: "Toast.CouldNotSaveOrder"}}},
};

export default (
  <Screen title={{key: "OrderForm.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload"
    rightItem={{title: {key: "Common.Save"}, onPress: actions.save}}>
    <Section header={{key: "OrderForm.NameHeader"}}>
      <TextInput value={dto.name} placeholder={{key: "OrderForm.NamePlaceholder"}} onChangeText={delegate.setName} maxLength={64} fill />
    </Section>
    <Section header={{key: "OrderForm.QuantityHeader"}}>
      <TextInput value={dto.quantity} placeholder={{key: "OrderForm.QuantityPlaceholder"}} onChangeText={delegate.setQuantity} numeric fill />
    </Section>
  </Screen>
);
