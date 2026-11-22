import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, ProfileHeader } from "uigen";

export const contract: ScreenContract = {
  content: {name: "text", peerId: "int64", chatPeerId: "int64", badgeGlyph: "text", badgeImage: "object", badgeAnimation: "object", badgeDetail: "text", status: "text", headerHeight: "int", showsHeader: "bool", detailTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Profile.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <ProfileHeader variant="user" userId={dto.peerId} title={dto.name}
      badge={dto.badgeGlyph} badgeTone="accent" badgeImage={dto.badgeImage}
      detail={dto.badgeDetail} status={dto.status}
      onAvatarPress={delegate.avatarTapped} onPhotoOpen={delegate.photoOpened} onStatusPress={delegate.statusTapped} />
    <Section header={{key: "Profile.Details"}}>
      <Cell title={dto.detailTitle} onPress={delegate.openDetails} />
    </Section>
  </Screen>
);
