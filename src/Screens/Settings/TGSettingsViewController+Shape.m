#import "TGImageDecode.h"
#import "TGDateUtils.h"
#import "TGAccountUsernamesViewController.h"
#import "TGAccountSettingsViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationManager.h"
#import "TGSettingsViewController.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGSessionsViewController.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGFoldersViewController.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGSettingsService.h"
#import "TGPreferenceFlags.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "TGSettingsViewControllerInternal.h"

@implementation TGSettingsViewController (Shape)

#pragma mark - account switch

+ (void)resetAutoDownloadPresetCacheForAccountSwitch {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGSettingsPresetDefaultsKey];
	[defaults synchronize];
}

#pragma mark - shape

+ (NSArray *)networkKinds {
	static NSArray *kinds = nil;
	if (!kinds)
		kinds = @[ @"wifi", @"mobile", @"roaming" ];
	return kinds;
}

+ (NSArray *)networkTitles {
	return @[ TGStr_NetworkUsageSettings_Wifi(),
		TGStr_NetworkUsageSettings_Cellular(),
		TGStr_Settings_Roaming() ];
}

+ (NSArray *)presetNames {
	static NSArray *names = nil;
	if (!names)
		names = @[ @"low", @"medium", @"high" ];
	return names;
}

+ (NSArray *)autosaveScopes {
	static NSArray *scopes = nil;
	if (!scopes)
		scopes = @[ @"private", @"groups", @"channels" ];
	return scopes;
}

+ (NSArray *)autosaveTitles {
	return @[ TGStr_ChatSettings_PrivateChats(),
		TGStr_ChatSettings_Groups(),
		TGStr_AutoDownloadSettings_Channels() ];
}

- (NSString *)presetNameForNetwork:(NSString *)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	if ([stored isKindOfClass:[NSDictionary class]] && [stored[kind] isKindOfClass:[NSString class]])
		return stored[kind];
	return nil;
}

- (void)rememberPreset:(NSString *)name forNetwork:(NSString *)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	NSMutableDictionary *next = [stored isKindOfClass:[NSDictionary class]]
		? [stored mutableCopy]
		: [NSMutableDictionary dictionary];
	if (name)
		next[kind] = name;
	else
		[next removeObjectForKey:kind];
	[[NSUserDefaults standardUserDefaults] setObject:next
											  forKey:TGSettingsPresetDefaultsKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSString *)titleForPresetName:(NSString *)name {
	if ([name isEqualToString:@"low"])
		return TGStr_AutoDownloadSettings_DataUsageLow();
	if ([name isEqualToString:@"high"])
		return TGStr_AutoDownloadSettings_DataUsageHigh();
	return TGStr_PhotoEditor_QualityMedium();
}

- (NSString *)detailForNetwork:(NSString *)kind {
	NSDictionary *mirror = [TGSettingsService autoDownloadSettingsForNetworkType:kind];
	if (!mirror)
		return TGStr_AutoDownloadSettings_NotSet();
	if (![mirror[@"enabled"] boolValue])
		return TGStr_PrivacySettings_PasscodeOff();

	NSString *name = [self presetNameForNetwork:kind];
	if (name)
		return [self titleForPresetName:name];

	NSMutableArray *on = [NSMutableArray array];
	if ([mirror[@"maxPhotoSize"] longLongValue] > 0)
		[on addObject:TGStr_AutoDownloadSettings_Photos()];
	if ([mirror[@"maxVideoSize"] longLongValue] > 0)
		[on addObject:TGStr_AutoDownloadSettings_Videos()];
	if ([mirror[@"maxOtherSize"] longLongValue] > 0)
		[on addObject:TGStr_AutoDownloadSettings_Files()];
	if (!on.count)
		return TGStr_AutoDownloadSettings_Nothing();
	return [on componentsJoinedByString:@", "];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if ((NSInteger)self.page == TGSettingsPageAutoDownload)
		return 2;
	if ((NSInteger)self.page == TGSettingsPageAutoDownloadKind)
		return 4;
	if ((NSInteger)self.page == TGSettingsPageAutosave)
		return 5;
	if ((NSInteger)self.page == TGSettingsPageDataUsage)
		return TGSettingsUsageSectionCount;
	if ((NSInteger)self.page == TGSettingsPageWallpaper)
		return 4;
	if ((NSInteger)self.page == TGSettingsPageChatListLayout)
		return 1;
	if ((NSInteger)self.page == TGSettingsPageTextSize)
		return 1;
	if ((NSInteger)self.page == TGSettingsPageNotificationExceptions)
		return [self canClearExceptions] ? 2 : 1;
	if ((NSInteger)self.page == TGSettingsPageNotificationSounds)
		return 1;
	if ((NSInteger)self.page == TGSettingsPageNotificationTone)
		return 1;
	if (self.page == TGSettingsPageRoot)
		return ([self showsSuggestions] ? 10 : 9) + (self.tableView.isEditing ? 1 : 0);
	switch (self.page) {
		case TGSettingsPageAppearance:
			return 3;
		case TGSettingsPageData:
			return 4;
		case TGSettingsPageNotifications:
			return TGSettingsNotifSectionCount;
		case TGSettingsPageLanguage:
			return 2;
		default:
			return 6;
	}
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if ((NSInteger)self.page == TGSettingsPageAutoDownload)
		return section == 0 ? (NSInteger)[TGSettingsViewController networkKinds].count : 1;
	if ((NSInteger)self.page == TGSettingsPageAutoDownloadKind)
		return [self autoDownloadKindRowsInSection:section];
	if ((NSInteger)self.page == TGSettingsPageAutosave)
		return [self autosaveRowsInSection:section];
	if ((NSInteger)self.page == TGSettingsPageDataUsage)
		return [self usageRowsInSection:section];
	if ((NSInteger)self.page == TGSettingsPageWallpaper)
		return [self wallpaperRowsInSection:section];
	if ((NSInteger)self.page == TGSettingsPageChatListLayout)
		return (NSInteger)[TGPreferenceFlags chatListLayouts].count;
	if ((NSInteger)self.page == TGSettingsPageTextSize)
		return (NSInteger)[TGTheme messageFontSizes].count;
	if ((NSInteger)self.page == TGSettingsPageNotificationExceptions)
		return section == 1
			? 1
			: (NSInteger)MAX((NSUInteger)1, self.exceptions.count);
	if ((NSInteger)self.page == TGSettingsPageNotificationSounds)
		return self.savedSoundsLoaded ? (NSInteger)self.savedSounds.count : 1;
	if ((NSInteger)self.page == TGSettingsPageNotificationTone)
		return (NSInteger)[TGNotificationManager builtInToneIds].count + 1;
	switch (self.page) {
		case TGSettingsPageAppearance:
			if (section == 0)
				return 1;
			if (section == 1)
				return 2;
			return 4;
		case TGSettingsPageData:
			if (section == 0)
				return 7;
			if (section == 1)
				return 4;
			if (section == 2)
				return 3;
			return 1;
		case TGSettingsPageNotifications:
			if (section <= TGSettingsNotifSectionChannels)
				return (NSInteger)[TGSettingsViewController
					notificationRowsForSection:section]
					.count;
			if (section == TGSettingsNotifSectionReactions)
				return 3;
			if (section == TGSettingsNotifSectionSounds)
				return 2;
			if (section == TGSettingsNotifSectionBadge)
				return 2;
			if (section == TGSettingsNotifSectionInApp)
				return 3;
			return 1;
		case TGSettingsPageLanguage:
			if (section == TGSettingsLanguageSectionTranslation)
				return 1;
			return (NSInteger)MAX((NSUInteger)1, self.languages.count);
		default:
			break;
	}

	return [self rootRowsInSection:section];
}

- (NSInteger)autosaveRowsInSection:(NSInteger)section {
	if (section == 3)
		return (NSInteger)MAX((NSUInteger)1, self.autosaveExceptions.count);
	if (section == 4)
		return 1;
	return 2;
}

- (NSInteger)usageRowsInSection:(NSInteger)section {
	if (section == TGSettingsUsageSectionTotal)
		return 2 + (NSInteger)self.usageNetworks.count;
	if (section == TGSettingsUsageSectionMedia)
		return (NSInteger)MAX((NSUInteger)1, self.usageMedia.count);
	if (section == TGSettingsUsageSectionCalls)
		return 2;
	return 1;
}

- (NSInteger)wallpaperRowsInSection:(NSInteger)section {
	if (section == 0)
		return [TGTheme shared].wallpaper ? 5 : 4;
	if (section == 1)
		return (NSInteger)[TGSettingsViewController builtinWallpaperNames].count;
	if (section == 3)
		return 1;
	if (self.backgroundsLoaded && self.backgrounds.count)
		return (NSInteger)self.backgrounds.count;
	return 1;
}

- (NSInteger)rootRowsInSection:(NSInteger)section {
	switch ([self rootKindForSection:section]) {
		case TGSettingsRootKindSuggestions:
			return (NSInteger)self.suggestions.count;
		case TGSettingsRootKindPhoto:
			return 1;
		case TGSettingsRootKindAccounts: {
			NSInteger rows = (NSInteger)[[TGAccountManager shared] accounts].count;
			return rows + ([[TGAccountManager shared] canAddAccount] ? 1 : 0);
		}
		case TGSettingsRootKindProfile:
			return (NSInteger)[TGSettingsViewController profileRows].count;
		case TGSettingsRootKindProxy:
			return (NSInteger)[TGSettingsViewController proxyRows].count;
		case TGSettingsRootKindShortcuts:
			return (NSInteger)[TGSettingsViewController shortcutRows].count - ([TGPreferenceFlags storiesEnabled] ? 0 : 1);
		case TGSettingsRootKindAdvanced:
			return (NSInteger)[TGSettingsViewController advancedRows].count;
		case TGSettingsRootKindPayment:
			return (NSInteger)[TGSettingsViewController paymentRows].count;
		case TGSettingsRootKindExtra:
			return (NSInteger)[TGSettingsViewController extraRows].count;
		case TGSettingsRootKindHelp:
			return (NSInteger)[TGSettingsViewController helpRows].count;
		default:
			break;
	}
	return 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if ((NSInteger)self.page == TGSettingsPageAutoDownload)
		return section == 0
			? TGStr_AutoDownloadSettings_DownloadAutomaticallyOn()
			: TGStr_Calls_TabTitle();
	if ((NSInteger)self.page == TGSettingsPageAutoDownloadKind)
		return [self autoDownloadKindHeaderForSection:section];
	if ((NSInteger)self.page == TGSettingsPageAutosave) {
		if (section == 3)
			return TGStr_Notifications_ExceptionsTitle();
		if (section == 4)
			return nil;
		return [TGSettingsViewController autosaveTitles][section];
	}
	if ((NSInteger)self.page == TGSettingsPageDataUsage) {
		if (section == TGSettingsUsageSectionTotal)
			return TGStr_Stats_Total();
		if (section == TGSettingsUsageSectionMedia)
			return TGStr_StorageManagement_TabMedia();
		if (section == TGSettingsUsageSectionCalls)
			return TGStr_Calls_TabTitle();
		return nil;
	}
	if ((NSInteger)self.page == TGSettingsPageWallpaper) {
		if (section == 1)
			return TGStr_Wallpaper_BuiltInSection();
		if (section == 2)
			return TGStr_Wallpaper_FromYourAccountSection();
		return nil;
	}
	switch (self.page) {
		case TGSettingsPageAppearance:
			if (section == 1)
				return TGStr_Appearance_MessageSection();
			if (section == 2)
				return TGStr_DialogList_Title();
			return nil;
		case TGSettingsPageNotifications:
			if (section <= TGSettingsNotifSectionChannels)
				return [TGSettingsViewController notificationScopeTitles][section];
			if (section == TGSettingsNotifSectionReactions)
				return TGStr_Notifications_Reactions_Title();
			if (section == TGSettingsNotifSectionStories)
				return TGStr_Notifications_StoriesTitle();
			if (section == TGSettingsNotifSectionContacts)
				return TGStr_Contacts_Title();
			if (section == TGSettingsNotifSectionSounds)
				return TGStr_Notifications_SoundsSection();
			if (section == TGSettingsNotifSectionBadge)
				return TGStr_Notifications_Badge();
			if (section == TGSettingsNotifSectionInApp)
				return TGStr_Notifications_InAppNotifications();
			return nil;
		case TGSettingsPageData:
			if (section == 1)
				return TGStr_ChatSettings_ContactsAndLinksSection();
			if (section == 2)
				return TGStr_ChatList_Archive();
			return nil;
		case TGSettingsPageLanguage:
			return section == TGSettingsLanguageSectionTranslation
				? TGStr_Translate_Languages_Translation()
				: TGStr_Localization_InterfaceLanguage();
		default:
			break;
	}
	return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	if ((NSInteger)self.page == TGSettingsPageAutoDownload)
		return [self autoDownloadFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageAutoDownloadKind)
		return [self autoDownloadKindFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageAutosave)
		return [self autosaveFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageDataUsage)
		return [self usageFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageWallpaper)
		return [self wallpaperFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageChatListLayout)
		return TGStr_ChatSettings_ChatListLayoutFooter();
	if ((NSInteger)self.page == TGSettingsPageTextSize)
		return TGStr_Appearance_TextSizeFooter();
	if (self.page == TGSettingsPageRoot)
		return [self rootFooterForSection:section];
	if (self.page == TGSettingsPageAppearance)
		return [self appearanceFooterForSection:section];
	if (self.page == TGSettingsPageNotifications)
		return [self notificationsFooterForSection:section];
	if ((NSInteger)self.page == TGSettingsPageNotificationSounds)
		return self.savedSoundsLoaded && !self.savedSounds.count
			? TGStr_Notifications_SavedSoundsEmptyFooter()
			: TGStr_Notifications_SavedSoundsHelpFooter();
	if ((NSInteger)self.page == TGSettingsPageNotificationTone)
		return TGStr_Notifications_ToneSectionFooter();
	if ((NSInteger)self.page == TGSettingsPageNotificationExceptions)
		return [self exceptionsFooterForSection:section];
	if (self.page == TGSettingsPageData && section == 0)
		return TGStr_Settings_DataSaverFooter();
	if (self.page == TGSettingsPageData && section == 1)
		return TGStr_ChatSettings_SyncContactsSectionFooter();
	if (self.page == TGSettingsPageLanguage)
		return TGStr_Localization_InterfaceFooter();
	return nil;
}

- (NSString *)autoDownloadFooterForSection:(NSInteger)section {
	return section == 0
		? TGStr_AutoDownloadSettings_NetworkStateFooter()
		: TGStr_AutoDownloadSettings_CallsNetworkFooter();
}

- (NSString *)autosaveFooterForSection:(NSInteger)section {
	if (section == 3)
		return TGStr_Autosave_ExceptionsSectionFooter();
	if (section == 4)
		return TGStr_Autosave_CameraRollSectionFooter();
	return nil;
}

- (NSString *)usageFooterForSection:(NSInteger)section {
	if (section == TGSettingsUsageSectionReset) {
		if (self.usageSince <= 0)
			return nil;
		return TGStr_DataUsage_InfoTotalUsageSinceTime([TGDateUtils stringForFullDateAndTime:(int)self.usageSince]);
	}
	if (section == TGSettingsUsageSectionCalls)
		return TGStr_DataUsage_CallsSectionFooter();
	return nil;
}

- (NSString *)wallpaperFooterForSection:(NSInteger)section {
	if (section == 0)
		return TGStr_Wallpaper_BlurSectionFooter();
	if (section == 1)
		return TGStr_Wallpaper_BuiltInSectionFooter();
	if (section == 3)
		return TGStr_Wallpaper_ManageListSectionFooter();
	if (section == 2)
		return [TGCapabilities canShowWallpaper]
			? TGStr_Wallpaper_PhotoAllowedSectionFooter()
			: TGStr_Settings_ThisDeviceHasTooLittleMemory();
	return nil;
}

- (NSString *)rootFooterForSection:(NSInteger)section {
	return nil;
}

- (NSString *)appearanceFooterForSection:(NSInteger)section {
	if (section == 1)
		return TGStr_Appearance_TextSizeFooter();
	if (section == 2)
		return TGStr_Appearance_ChatsSectionFooter();
	return nil;
}

- (NSString *)notificationsFooterForSection:(NSInteger)section {
	if (section == TGSettingsNotifSectionReactions)
		return TGStr_Notifications_ReactionsSectionFooter();
	if (section == TGSettingsNotifSectionSounds)
		return TGStr_Notifications_SoundsSectionFooter();
	if (section == TGSettingsNotifSectionContacts)
		return TGStr_Notifications_ContactsSectionFooter();
	if (section == TGSettingsNotifSectionReset)
		return TGStr_Notifications_ResetSectionFooter();
	if (section == TGSettingsNotifSectionBadge)
		return TGStr_Notifications_BadgeSectionFooter();
	if (section == TGSettingsNotifSectionInApp)
		return TGStr_Notifications_InAppSectionFooter();
	return nil;
}

- (NSString *)exceptionsFooterForSection:(NSInteger)section {
	if (section == 1)
		return TGStr_NotificationExceptions_ReturnToDefaultFooter();
	return [self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]
		? TGStr_NotificationExceptions_StoryOverrideFooter()
		: TGStr_NotificationExceptions_ChatOverrideFooter();
}

@end
