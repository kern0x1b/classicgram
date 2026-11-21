import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    autosaveFailed: "bool", channelRows: {list: "item"}, exceptionRows: {list: "item"},
    groupRows: {list: "item"}, isLoading: "bool", privateRows: {list: "item"},
  },
  item: {identifier: "text", title: "text", detail: "text", on: "bool", isPlaceholder: "bool", isException: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    autosaveFailed: {bridge: "autosaveFailed", args: []},
    isLoading: {bridge: "isLoading", args: []},
  },
  lists: {
    privateRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutosaveFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGAutosaveIdentifier"},
        title: {from: "title", via: "TGAutosaveTitle"},
        detail: {from: "detail", via: "TGAutosaveDetail"},
        on: {from: "on", via: "TGAutosaveOn"},
        isPlaceholder: {from: "isPlaceholder", via: "TGAutosaveIsPlaceholder"},
        isException: {from: "isException", via: "TGAutosaveIsException"},
      }},
    groupRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutosaveFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGAutosaveIdentifier"},
        title: {from: "title", via: "TGAutosaveTitle"},
        detail: {from: "detail", via: "TGAutosaveDetail"},
        on: {from: "on", via: "TGAutosaveOn"},
        isPlaceholder: {from: "isPlaceholder", via: "TGAutosaveIsPlaceholder"},
        isException: {from: "isException", via: "TGAutosaveIsException"},
      }},
    channelRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutosaveFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGAutosaveIdentifier"},
        title: {from: "title", via: "TGAutosaveTitle"},
        detail: {from: "detail", via: "TGAutosaveDetail"},
        on: {from: "on", via: "TGAutosaveOn"},
        isPlaceholder: {from: "isPlaceholder", via: "TGAutosaveIsPlaceholder"},
        isException: {from: "isException", via: "TGAutosaveIsException"},
      }},
    exceptionRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutosaveFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGAutosaveIdentifier"},
        title: {from: "title", via: "TGAutosaveTitle"},
        detail: {from: "detail", via: "TGAutosaveDetail"},
        on: {from: "on", via: "TGAutosaveOn"},
        isPlaceholder: {from: "isPlaceholder", via: "TGAutosaveIsPlaceholder"},
        isException: {from: "isException", via: "TGAutosaveIsException"},
      }},
  },
};

export default (
  <Screen title={{key: "Preview.SaveToCameraRoll"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "ChatSettings.PrivateChats"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.autosaveFailed}}>
      <FlatList data={dto.privateRows} keyExtractor="identifier">
        <Cell title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "ChatSettings.Groups"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.autosaveFailed}}>
      <FlatList data={dto.groupRows} keyExtractor="identifier">
        <Cell title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "AutoDownloadSettings.Channels"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.autosaveFailed}}>
      <FlatList data={dto.channelRows} keyExtractor="identifier">
        <Cell title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section when={dto.autosaveFailed} untitledHeader={14}>
      <Cell title={{key: "Common.Retry"}} onPress={delegate.retryPressed} />
    </Section>
    <Section header={{key: "Notifications.ExceptionsTitle"}} footer={{key: "Autosave.ExceptionsSectionFooter"}}>
      <FlatList data={dto.exceptionRows} keyExtractor="identifier">
        <Cell when={item.isPlaceholder} title={item.title} detail="" tone="muted" />
        <Cell when={item.isException} title={item.title} subtitle={item.detail} titleStyle="bold17" />
      </FlatList>
    </Section>
    <Section footer={{key: "Autosave.CameraRollSectionFooter"}}>
      <Cell title={{key: "Autosave.DeleteAllExceptions"}} destructive onPress={delegate.confirmClearAutosaveExceptions} />
    </Section>
  </Screen>
);
