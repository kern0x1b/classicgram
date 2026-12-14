import type { ScreenContract } from "uigen";
import { Screen, Section, SectionList, Component, SearchBar } from "uigen";

export const contract: ScreenContract = {
  content: {contacts: {list: "item"}, hasBanner: "bool", bannerTitle: "text", showsActions: "bool", showsLink: "bool", hasLeadingSections: "bool", indexTitles: "texts", showsSort: "bool"},
  item: {userId: "int64", sectionTitle: "text", groupIndex: "int", rowData: "object", canDelete: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {hasBanner: {bridge: "hasBanner", args: []}, bannerTitle: {bridge: "bannerTitle", args: []}, showsActions: {bridge: "showsActions", args: []}, showsLink: {bridge: "showsLink", args: []}, hasLeadingSections: {bridge: "hasLeadingSections", args: []}, indexTitles: {bridge: "indexTitles", args: []}, showsSort: {bridge: "showsSort", args: []}},
  list: {items: "contacts", model: "TGContactRowData", access: "object", imports: ["TGContactRowData.h"],
    fields: {userId: {from: "userId"}, sectionTitle: {from: "sectionTitle"}, groupIndex: {from: "groupIndex"}, rowData: {from: "self", via: "TGContactRowDataOfRow"}, canDelete: {from: "removable"}}},
};

export default (
  <Screen title={{key: "Contacts.Title"}} tableStyle="plain" fidelity="plain_rows" indexTitles={dto.indexTitles}
    onRefresh={delegate.reloadContacts}
    leftItem={{title: {key: "Contacts.Sort"}, onPress: delegate.sortTapped, visible: dto.showsSort}}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.searchChanged} />
    <Section when={dto.hasBanner}>
      <Component data={{type: "TGContactBannerData", factory: "dataWithTitle:", args: [dto.bannerTitle]}} height={40} onPress={delegate.bannerPressed} />
    </Section>
    <Section when={dto.showsActions}>
      <Component id="contact_invite" data={{type: "TGContactActionData", factory: "inviteData", args: []}} height={44} onPress={delegate.inviteFriendsTapped} />
      <Component data={{type: "TGContactActionData", factory: "newGroupData", args: []}} height={44} onPress={delegate.newGroupTapped} />
      <Component data={{type: "TGContactActionData", factory: "newChannelData", args: []}} height={44} onPress={delegate.newChannelTapped} />
      <Component id="contact_link" when={dto.showsLink} data={{type: "TGContactActionData", factory: "linkData", args: []}} height={44} onPress={delegate.contactLinkTapped} />
    </Section>
    <SectionList data={dto.contacts} keyExtractor="userId" sectionExtractor="sectionTitle"
      headerSlot={{type: "TGContactDividerData", factory: "dataWithTitle:groupIndex:leading:", args: [item.sectionTitle, item.groupIndex, dto.hasLeadingSections], height: 25}}>
      <Component data={{type: "TGContactRowData", factory: "dataWithRow:", args: [item.rowData]}} height={51}
        onPress={{select: true}} onLongPress={{longPress: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}}
        removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.canDelete} />
    </SectionList>
  </Screen>
);
