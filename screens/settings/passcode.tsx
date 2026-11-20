import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {isPasscodeSet: "bool", isSimplePasscode: "bool", autoLockSeconds: "int"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    isPasscodeSet: {bridge: "isPasscodeSet", args: []},
    isSimplePasscode: {bridge: "isSimplePasscode", args: []},
    autoLockSeconds: {bridge: "autoLockSeconds", args: []},
  },
};

export default (
  <Screen title={{key: "PrivacySettings.Passcode"}} tableStyle="grouped" fidelity="passcode_lock">
    <Section id="lock" footer={{key: "Passcode.OnFooter"}}>
      <Cell id="lock" title={{key: "PrivacySettings.Passcode"}} accessory="switch" value={dto.isPasscodeSet} onValueChange={delegate.setPasscodeLockOn} />
    </Section>
    <Section id="security" when={dto.isPasscodeSet} footer={{key: "Passcode.AutoLockAndSimpleFooter"}}>
      <Cell id="auto_lock" title={{key: "PasscodeSettings.AutoLock"}} accessory="choice" current={dto.autoLockSeconds} options={[
        {title: {key: "Passcode.AutoLockImmediately"}, value: 0},
        {title: {key: "PasscodeSettings.AutoLock.IfAwayFor_1minute"}, value: 60},
        {title: {key: "PasscodeSettings.AutoLock.IfAwayFor_5minutes"}, value: 300},
        {title: {key: "PasscodeSettings.AutoLock.IfAwayFor_1hour"}, value: 3600},
        {title: {key: "PasscodeSettings.AutoLock.IfAwayFor_5hours"}, value: 18000},
      ]} onChoose={delegate.setAutoLockSeconds} />
      <Cell id="simple" title={{key: "PasscodeSettings.SimplePasscode"}} accessory="switch" value={dto.isSimplePasscode} onValueChange={delegate.setSimplePasscodeOn} />
      <Cell id="change" title={{key: "PasscodeSettings.ChangePasscode"}} accessory="link" tone="accent" onPress={delegate.changePasscode} />
    </Section>
  </Screen>
);
