import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    screenTitle: "text", saveEnabled: "bool", enabled: "bool", enabledTitle: "text", enabledFooter: "text", formFailed: "bool",
    messageHeader: "text", messageFooter: "text", messageInvalid: "bool",
    recipientsFooter: "text", recipientsInvalid: "bool", scheduleFooter: "text", scheduleInvalid: "bool", shortcutDetail: "text", hasPreview: "bool", shortcutPreview: "text",
    recipientExistingChats: "bool", recipientNewChats: "bool", recipientContacts: "bool", recipientNonContacts: "bool",
    scheduleHeader: "text", isGreeting: "bool", isAway: "bool", isCustomSchedule: "bool",
    inactivityText: "text", scheduleText: "text", startDateText: "text", endDateText: "text", offlineOnly: "bool",
  },
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    saveEnabled: {bridge: "saveEnabled", args: []},
    enabled: {bridge: "enabled", args: []},
    enabledTitle: {bridge: "enabledTitle", args: []},
    enabledFooter: {bridge: "enabledFooter", args: []},
    formFailed: {bridge: "formFailed", args: []},
    messageFooter: {bridge: "messageFooter", args: []},
    messageInvalid: {bridge: "messageInvalid", args: []},
    recipientsFooter: {bridge: "recipientsFooter", args: []},
    recipientsInvalid: {bridge: "recipientsInvalid", args: []},
    scheduleFooter: {bridge: "scheduleFooter", args: []},
    scheduleInvalid: {bridge: "scheduleInvalid", args: []},
    messageHeader: {bridge: "messageHeader", args: []},
    shortcutDetail: {bridge: "shortcutDetail", args: []},
    hasPreview: {bridge: "hasPreview", args: []},
    shortcutPreview: {bridge: "shortcutPreview", args: []},
    recipientExistingChats: {bridge: "recipientExistingChats", args: []},
    recipientNewChats: {bridge: "recipientNewChats", args: []},
    recipientContacts: {bridge: "recipientContacts", args: []},
    recipientNonContacts: {bridge: "recipientNonContacts", args: []},
    scheduleHeader: {bridge: "scheduleHeader", args: []},
    isGreeting: {bridge: "isGreeting", args: []},
    isAway: {bridge: "isAway", args: []},
    isCustomSchedule: {bridge: "isCustomSchedule", args: []},
    inactivityText: {bridge: "inactivityText", args: []},
    scheduleText: {bridge: "scheduleText", args: []},
    startDateText: {bridge: "startDateText", args: []},
    endDateText: {bridge: "endDateText", args: []},
    offlineOnly: {bridge: "offlineOnly", args: []},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_leading"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.saveEnabled}}>
    <Section footer={dto.enabledFooter} footerNegative={dto.formFailed}>
      <Cell id="enabled" title={dto.enabledTitle} accessory="switch" value={dto.enabled} onValueChange={delegate.setEnabled} />
    </Section>
    <Section header={dto.messageHeader} footer={dto.messageFooter} footerNegative={dto.messageInvalid}>
      <Cell id="message" title={{key: "Conversation.InputTextPlaceholder"}} detail={dto.shortcutDetail} accessory="disclosure" onPress={delegate.openMessagePicker} />
      <Cell id="message.preview" when={dto.hasPreview} title={dto.shortcutPreview} detail="" />
    </Section>
    <Section header={{key: "BusinessMessageSetup.RecipientsSectionHeader"}}
             footer={dto.recipientsFooter} footerNegative={dto.recipientsInvalid}>
      <Cell id="recipients.existing" title={{key: "BusinessMessageSetup.Recipients.CategoryExistingChats"}} accessory="switch" value={dto.recipientExistingChats} onValueChange={delegate.setRecipientExistingChats} />
      <Cell id="recipients.new" title={{key: "BusinessMessageSetup.Recipients.CategoryNewChats"}} accessory="switch" value={dto.recipientNewChats} onValueChange={delegate.setRecipientNewChats} />
      <Cell id="recipients.contacts" title={{key: "BusinessMessageSetup.Recipients.CategoryContacts"}} accessory="switch" value={dto.recipientContacts} onValueChange={delegate.setRecipientContacts} />
      <Cell id="recipients.non_contacts" title={{key: "BusinessMessageSetup.Recipients.CategoryNonContacts"}} accessory="switch" value={dto.recipientNonContacts} onValueChange={delegate.setRecipientNonContacts} />
    </Section>
    <Section header={dto.scheduleHeader} footer={dto.scheduleFooter} footerNegative={dto.scheduleInvalid}>
      <Cell id="inactivity" when={dto.isGreeting} title={{key: "Business.InactiveFor"}} detail={dto.inactivityText} accessory="disclosure" onPress={delegate.openInactivityPicker} />
      <Cell id="schedule" when={dto.isAway} title={{key: "BusinessMessageSetup.ScheduleSectionHeader"}} detail={dto.scheduleText} accessory="disclosure" onPress={delegate.openSchedulePicker} />
      <Cell id="start" when={dto.isCustomSchedule} title={{key: "BusinessMessageSetup.ScheduleStartTime"}} detail={dto.startDateText} accessory="disclosure" onPress={delegate.openStartDatePicker} />
      <Cell id="end" when={dto.isCustomSchedule} title={{key: "BoostGift.DateEnds"}} detail={dto.endDateText} accessory="disclosure" onPress={delegate.openEndDatePicker} />
      <Cell id="offline" when={dto.isAway} title={{key: "BusinessMessageSetup.SendWhenOffline"}} accessory="switch" value={dto.offlineOnly} onValueChange={delegate.setOfflineOnly} />
    </Section>
  </Screen>
);
