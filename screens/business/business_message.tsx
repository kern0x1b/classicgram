import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    enabled: {list: "item"},
    message: {list: "item"},
    recipients: {list: "item"},
    schedule: {list: "item"},
    screenTitle: "text",
    kind: "int",
    canSave: "bool",
    loaded: "bool",
    loadFailed: "bool",
    enabledFooter: "text",
    messageHeader: "text",
    scheduleHeader: "text",
  },
  item: {
    identifier: "text",
    isSwitch: "bool",
    isDisclosure: "bool",
    isValue: "bool",
    title: "text",
    detail: "text",
    on: "bool",
  },
  lists: {
    enabled: {
      model: "TGBusinessMessageEnabledModel",
      access: "dictionary",
      imports: ["TGBusinessMessageEnabledFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGBusinessMessageEnabledIdentifier"},
        isSwitch: {from: "isSwitch", via: "TGBusinessMessageEnabledIsSwitch"},
        isDisclosure: {from: "isDisclosure", via: "TGBusinessMessageEnabledIsDisclosure"},
        isValue: {from: "isValue", via: "TGBusinessMessageEnabledIsValue"},
        title: {from: "title", via: "TGBusinessMessageEnabledTitle"},
        detail: {from: "detail", via: "TGBusinessMessageEnabledDetail"},
        on: {from: "on", via: "TGBusinessMessageEnabledOn"},
      },
    },
    message: {
      model: "TGBusinessMessageMessageModel",
      access: "dictionary",
      imports: ["TGBusinessMessageMessageFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGBusinessMessageMessageIdentifier"},
        isSwitch: {from: "isSwitch", via: "TGBusinessMessageMessageIsSwitch"},
        isDisclosure: {from: "isDisclosure", via: "TGBusinessMessageMessageIsDisclosure"},
        isValue: {from: "isValue", via: "TGBusinessMessageMessageIsValue"},
        title: {from: "title", via: "TGBusinessMessageMessageTitle"},
        detail: {from: "detail", via: "TGBusinessMessageMessageDetail"},
        on: {from: "on", via: "TGBusinessMessageMessageOn"},
      },
    },
    recipients: {
      model: "TGBusinessMessageRecipientsModel",
      access: "dictionary",
      imports: ["TGBusinessMessageRecipientsFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGBusinessMessageRecipientsIdentifier"},
        isSwitch: {from: "isSwitch", via: "TGBusinessMessageRecipientsIsSwitch"},
        isDisclosure: {from: "isDisclosure", via: "TGBusinessMessageRecipientsIsDisclosure"},
        isValue: {from: "isValue", via: "TGBusinessMessageRecipientsIsValue"},
        title: {from: "title", via: "TGBusinessMessageRecipientsTitle"},
        detail: {from: "detail", via: "TGBusinessMessageRecipientsDetail"},
        on: {from: "on", via: "TGBusinessMessageRecipientsOn"},
      },
    },
    schedule: {
      model: "TGBusinessMessageScheduleModel",
      access: "dictionary",
      imports: ["TGBusinessMessageScheduleFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGBusinessMessageScheduleIdentifier"},
        isSwitch: {from: "isSwitch", via: "TGBusinessMessageScheduleIsSwitch"},
        isDisclosure: {from: "isDisclosure", via: "TGBusinessMessageScheduleIsDisclosure"},
        isValue: {from: "isValue", via: "TGBusinessMessageScheduleIsValue"},
        title: {from: "title", via: "TGBusinessMessageScheduleTitle"},
        detail: {from: "detail", via: "TGBusinessMessageScheduleDetail"},
        on: {from: "on", via: "TGBusinessMessageScheduleOn"},
      },
    },
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    kind: {bridge: "kind", args: []},
    canSave: {bridge: "canSave", args: []},
    loaded: {bridge: "loaded", args: []},
    loadFailed: {bridge: "loadFailed", args: []},
    enabledFooter: {bridge: "enabledFooter", args: []},
    messageHeader: {bridge: "messageHeader", args: []},
    scheduleHeader: {bridge: "scheduleHeader", args: []},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_leading"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.canSave}}>
    <Section footer={dto.enabledFooter}>
      <FlatList data={dto.enabled} keyExtractor="identifier">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={dto.messageHeader}>
      <FlatList data={dto.message} keyExtractor="identifier">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isValue} title={item.title} subtitle={item.detail} />
      </FlatList>
    </Section>
    <Section header={{key: "BusinessMessageSetup.RecipientsSectionHeader"}}
             footer={{key: "BusinessMessageSetup.Recipients.AwayMessageFooter"}}>
      <FlatList data={dto.recipients} keyExtractor="identifier">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={dto.scheduleHeader}>
      <FlatList data={dto.schedule} keyExtractor="identifier">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
  </Screen>
);