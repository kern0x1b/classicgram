import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, ProfileHeader, PhotoViewer } from "uigen";

export const contract: ScreenContract = {
  content: {name: "text", peerId: "int64", photoIndex: "int", showsViewer: "bool", detailTitle: "text", photos: {list: "item"}},
  item: {image: "object", needsDownload: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    name: {bridge: "peerName", args: []},
    peerId: {bridge: "peerIdValue", args: []},
    photoIndex: {bridge: "photoIndexValue", args: []},
    showsViewer: {bridge: "viewerShown", args: []},
    detailTitle: {bridge: "detailTitleValue", args: []},
  },
  list: {items: "photos", model: "AcmePhoto", access: "object", imports: ["AcmePhoto.h"],
    fields: {image: {from: "image"}, needsDownload: {from: "needsDownload"}}},
};

export default (
  <Screen title={{key: "Profile.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <ProfileHeader variant="user" userId={dto.peerId} title={dto.name}
      onAvatarPress={delegate.avatarTapped} onPhotoOpen={delegate.photoOpened} onStatusPress={delegate.statusTapped} />
    <PhotoViewer photos={dto.photos} index={dto.photoIndex}
      onPageChange={delegate.photoPaged} onLongPress={delegate.photoLongPressed}
      onPhotoRequest={delegate.photoRequested} />
    <Section header={{key: "Profile.Details"}}>
      <Cell title={dto.detailTitle} onPress={delegate.openDetails} />
    </Section>
  </Screen>
);
