import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    isLoading: "bool", isUnset: "bool", hasPassword: "bool", hasHint: "bool", hint: "text", passwordStatusText: "text",
    showsEmailCode: "bool", showsChangeEmail: "bool", showsSetupEmail: "bool",
    awaitingCancellableReset: "bool", canStartReset: "bool",
    statusFooter: "text", removalFooter: "text",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    isLoading: {bridge: "isLoading", args: []},
    isUnset: {bridge: "isUnset", args: []},
    hasPassword: {bridge: "hasPassword", args: []},
    hasHint: {bridge: "hasHint", args: []},
    hint: {bridge: "hint", args: []},
    passwordStatusText: {bridge: "passwordStatusText", args: []},
    showsEmailCode: {bridge: "showsEmailCode", args: []},
    showsChangeEmail: {bridge: "showsChangeEmail", args: []},
    showsSetupEmail: {bridge: "showsSetupEmail", args: []},
    awaitingCancellableReset: {bridge: "awaitingCancellableReset", args: []},
    canStartReset: {bridge: "canStartReset", args: []},
    statusFooter: {bridge: "statusFooter", args: []},
    removalFooter: {bridge: "removalFooter", args: []},
  },
};

export default (
  <Screen title={{key: "PrivacySettings.TwoStepAuth"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section when={dto.isLoading} footer={{key: "TwoStepAuth.FooterLoading"}} />
    <Section when={dto.isUnset} footer={{key: "TwoStepAuth.NoPasswordFooter"}}>
      <Cell title={{key: "TwoStepAuth.SetPassword"}} accessory="link" tone="accent" onPress={delegate.startSetPassword} />
    </Section>
    <Section when={dto.hasPassword} footer={dto.statusFooter}>
      <Cell title={{key: "LoginPassword.PasswordPlaceholder"}} detail={dto.passwordStatusText} />
      <Cell when={dto.hasHint} title={{key: "TwoStepAuth.HintPlaceholder"}} detail={dto.hint} />
    </Section>
    <Section when={dto.hasPassword}>
      <Cell title={{key: "TwoStepAuth.ChangePassword"}} accessory="link" tone="accent" onPress={delegate.startChangePassword} />
      <Cell when={dto.showsEmailCode} title={{key: "TwoStepAuth.EnterEmailCode"}} accessory="link" tone="accent" onPress={delegate.recoveryEmailPressed} />
      <Cell when={dto.showsChangeEmail} title={{key: "TwoStepAuth.ChangeEmail"}} accessory="link" tone="accent" onPress={delegate.recoveryEmailPressed} />
      <Cell when={dto.showsSetupEmail} title={{key: "TwoStepAuth.SetupEmail"}} accessory="link" tone="accent" onPress={delegate.recoveryEmailPressed} />
    </Section>
    <Section when={dto.hasPassword} footer={dto.removalFooter}>
      <Cell id="remove_password" title={{key: "TwoStepAuth.RemovePassword"}} destructive onPress={delegate.confirmDisablingPassword} />
      <Cell when={dto.awaitingCancellableReset} title={{key: "TwoStepAuth.CancelResetTitle"}} accessory="link" tone="accent" onPress={delegate.resetRowPressed} />
      <Cell id="start_reset" when={dto.canStartReset} title={{key: "TwoStepAuth.RecoveryUnavailableResetTitle"}} accessory="link" tone="destructive" onPress={delegate.resetRowPressed} />
    </Section>
  </Screen>
);
