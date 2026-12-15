import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {caption: "text", link: "text", hasLink: "bool", linkCopyTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "PeerInfo.QRCode.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={dto.caption}>
      <Component data={{type: "TGTableQRCodeData", factory: "dataWithText:", args: [dto.link]}} height={260} />
    </Section>
    <Section when={dto.hasLink}>
      <Cell title={dto.link} titleLines={0} titleStyle="default" />
      <Cell title={dto.linkCopyTitle} onPress={delegate.copyLink} />
    </Section>
  </Screen>
);
