import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    currentRows: {list: "item"},
    otherRows: {list: "item"},
    hasCurrent: "bool",
    hasOthers: "bool",
    isLoading: "bool",
    loadFailed: "bool",
    isLoaded: "bool",
    othersTitle: "text",
    ttlTitle: "text",
  },
  item: {identifier: "int64", title: "text", subtitle: "text", unconfirmed: "bool", confirmed: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    hasCurrent: {bridge: "hasCurrent", args: []},
    hasOthers: {bridge: "hasOthers", args: []},
    isLoading: {bridge: "isLoading", args: []},
    loadFailed: {bridge: "loadFailed", args: []},
    isLoaded: {bridge: "isLoaded", args: []},
    othersTitle: {bridge: "othersTitle", args: []},
    ttlTitle: {bridge: "ttlTitle", args: []},
  },
  lists: {
    currentRows: {
      model: "TDSession", access: "object", imports: ["TDSession.h", "TGSessionFields.h"],
      fields: {
        identifier: {from: "identifier"},
        title: {from: "self", via: "TGSessionTitle"},
        subtitle: {from: "self", via: "TGSessionSubtitle"},
        unconfirmed: {from: "self", via: "TGSessionUnconfirmed"},
        confirmed: {from: "self", via: "TGSessionConfirmed"},
      },
    },
    otherRows: {
      model: "TDSession", access: "object", imports: ["TDSession.h", "TGSessionFields.h"],
      fields: {
        identifier: {from: "identifier"},
        title: {from: "self", via: "TGSessionTitle"},
        subtitle: {from: "self", via: "TGSessionSubtitle"},
        unconfirmed: {from: "self", via: "TGSessionUnconfirmed"},
        confirmed: {from: "self", via: "TGSessionConfirmed"},
      },
    },
  },
};

export default (
  <Screen title={{key: "Settings.Devices"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section untitledHeader={14} footer={{key: "AuthSessions.ScanFooter"}}>
      <Cell title={{key: "AuthSessions.LinkDesktopDevice"}} accessory="disclosure" titleStyle="bold17" onPress={delegate.scanLoginCode} />
    </Section>
    <Section when={dto.hasCurrent} header={{key: "AuthSessions.CurrentSession"}}>
      <FlatList data={dto.currentRows} keyExtractor="identifier">
        <Cell when={item.unconfirmed} title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="default" detailLines={2} detailTone="destructive" />
        <Cell when={item.confirmed} title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="default" detailLines={2} detailTone="disabled" />
      </FlatList>
    </Section>
    <Section untitledHeader={14} header={dto.othersTitle} footer={{key: "AuthSessions.TapToSeeDetails"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading,
               failed: {key: "AuthSessions.SessionsLoadFailed"}, failedWhen: dto.loadFailed,
               empty: {key: "AuthSessions.NoOtherActiveSessions"}}}
      removeTitle={{key: "AuthSessions.Terminate"}} onRemove={delegate.terminateRowAt}>
      <FlatList data={dto.otherRows} keyExtractor="identifier">
        <Cell when={item.unconfirmed} title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="default" detailLines={2} detailTone="destructive" accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.confirmed} title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="default" detailLines={2} detailTone="disabled" accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.hasOthers} untitledHeader={14}>
      <Cell title={{key: "AuthSessions.TerminateOtherSessions"}} destructive={true} onPress={delegate.confirmTerminateAll} />
    </Section>
    <Section when={dto.isLoaded} header={{key: "AuthSessions.TerminateIfAwayTitle"}} footer={{key: "AuthSessions.TerminateIfAwayFooter"}}>
      <Cell id="terminate_if_away" title={{key: "AuthSessions.TerminateIfAwayFor"}} accessory="disclosure" titleStyle="bold17" detail={dto.ttlTitle} detailStyle="regular16" onPress={delegate.showTtlPicker} />
    </Section>
  </Screen>
);
