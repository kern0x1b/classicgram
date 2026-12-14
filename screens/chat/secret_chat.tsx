import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    screenTitle: "text",
    stateHeader: "text", stateFooter: "text", stateText: "text",
    autodeleteHeader: "text", autodeleteFooter: "text",
    ttlDetail: "text", defaultDetail: "text", openDetail: "text",
    hasFingerprint: "bool", fingerprintImage: "object", fingerprintCaption: "text", fingerprintHash: "text",
  },
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={dto.stateHeader} footer={dto.stateFooter}>
      <Cell title={{key: "SecretChat.Status"}} detail={dto.stateText} />
      <Cell title={{key: "SavedMessages.OpenChat"}} accessory="disclosure" detail={dto.openDetail} onPress={delegate.openChat} />
    </Section>
    <Section header={dto.autodeleteHeader} footer={dto.autodeleteFooter}>
      <Cell id="ttl" title={{key: "AutoremoveSetup.Title"}} accessory="disclosure" detail={dto.ttlDetail} onPress={delegate.chooseTTL} />
      <Cell id="default_ttl" title={{key: "SecretChat.DefaultForNewChats"}} accessory="disclosure" detail={dto.defaultDetail} onPress={delegate.chooseDefaultTTL} />
    </Section>
    <Section untitledHeader={14}>
      <Cell title={{key: "SecretChat.Terminate"}} destructive onPress={delegate.confirmTerminate} />
    </Section>
    <Section untitledHeader={14}>
      <Component when={dto.hasFingerprint}
        data={{type: "TGTableFingerprintData", factory: "dataWithImage:caption:fingerprint:", args: [dto.fingerprintImage, dto.fingerprintCaption, dto.fingerprintHash]}}
        height={210} />
    </Section>
  </Screen>
);
