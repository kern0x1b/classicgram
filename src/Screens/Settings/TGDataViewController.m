#import "TDLib.h"
#import "TGComplaintAlert.h"
#import "TGFriendlyError.h"
#import "TGDataViewController.h"
#import "TGNetworkDerivation.h"
#import "TGDataScreen.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGAutoDownloadViewController.h"
#import "TGAutosaveViewController.h"
#import "TGByteFormat.h"
#import "TGStorageClearing.h"
#import "TGContactsService.h"
#import "TGDataUsageViewController.h"
#import "TGDevice.h"
#import "TGDeviceViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGSettingsService.h"
#import "TGSettingsDefaults.h"
#import "TGSnackbar.h"
#import "TGStorageViewController.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGAlertView.h"

static NSString *const TGSettingsTopChatsOption = @"disable_top_chats";

typedef NS_ENUM(NSInteger, TGDataSaverRestore) {
	TGDataSaverRestoreCustomSettings,
	TGDataSaverRestorePreset,
	TGDataSaverRestoreUnsavedPreset,
};

static NSString *const TGDataSaverUnsavedPresetName = @"high";

static TGDataSaverRestore TGDataSaverRestoreFor(TDAutoDownloadSettings *customSettings, NSString *presetName) {
	if (customSettings)
		return TGDataSaverRestoreCustomSettings;
	if (presetName)
		return TGDataSaverRestorePreset;
	return TGDataSaverRestoreUnsavedPreset;
}

static NSArray *TGDataArchiveKeys(void) {
	return @[ @"archiveUnknownSenders", @"keepUnmutedArchived", @"keepFoldersArchived" ];
}

static NSArray *TGDataArchiveTitles(void) {
	return @[ TGStr_PrivacySettings_AutoArchive(),
		TGStr_ArchiveSettings_KeepUnmuted(),
		TGStr_ArchiveSettings_KeepFolders() ];
}

@interface TGDataViewController () <TGDataScreenSource, UIAlertViewDelegate>

@property (nonatomic, strong) NSMutableDictionary *archive;
@property (nonatomic, assign) BOOL topChatsDisabled;
@property (nonatomic, assign) BOOL topChatsLoaded;

@end

@implementation TGDataViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	_archive = [NSMutableDictionary dictionary];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadDataPage];
}

- (void)loadDataPage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService archiveSettingsWithCompletion:^(NSDictionary *settings, TDError *error) {
		if (!error && [settings isKindOfClass:[NSDictionary class]])
			[weakSelf.archive addEntriesFromDictionary:settings];
		[weakSelf refreshScreen];
	}];

	[TGSettingsService optionNamed:TGSettingsTopChatsOption completion:^(TDOptionValue *value, TDError *error) {
		if (error)
			return;
		weakSelf.topChatsDisabled = [TGNetworkOptionNumber(value) boolValue];
		weakSelf.topChatsLoaded = YES;
		[weakSelf refreshScreen];
	}];
}

- (void)openCache {
	[self.navigationController pushViewController:[[TGStorageViewController alloc] init] animated:YES];
}

- (void)openDataUsage {
	[self.navigationController pushViewController:[[TGDataUsageViewController alloc] init] animated:YES];
}

- (void)openAutoDownload {
	[self.navigationController pushViewController:[[TGAutoDownloadViewController alloc] init] animated:YES];
}

- (void)openAutosave {
	[self.navigationController pushViewController:[[TGAutosaveViewController alloc] init] animated:YES];
}

- (void)openDevice {
	[self.navigationController pushViewController:[[TGDeviceViewController alloc] init] animated:YES];
}

- (void)openWebBrowser {
	[self.navigationController pushViewController:[[TGWebBrowserSettingsViewController alloc] init] animated:YES];
}

- (BOOL)dataSaver {
	return [TGPreferences dataSaver];
}

- (void)setDataSaver:(BOOL)enabled {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDataSaverEnabled:enabled completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf refreshScreen];
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotChangeDataSaver()
							seconds:2
						   onCommit:nil];
			return;
		}
		[strongSelf applyDataSaver:enabled];
	}];
}

- (void)applyDataSaver:(BOOL)on {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[TGPreferences setDataSaver:on];

	__weak typeof(self) weakSelf = self;
	void (^reportFailure)(void) = ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
						seconds:2
					   onCommit:nil];
	};

	if (on) {
		NSDictionary *current = [defaults objectForKey:TGSettingsPresetDefaultsKey];
		[defaults setObject:([current isKindOfClass:[NSDictionary class]] ? current : @{})
					 forKey:TGSettingsSavedPresetsKey];
		NSMutableDictionary *customSettings = [NSMutableDictionary dictionary];
		for (NSString *kind in [TGAutoDownloadPresets networkKinds]) {
			NSString *name = ([current isKindOfClass:[NSDictionary class]] && [current[kind] isKindOfClass:[NSString class]])
				? current[kind]
				: nil;
			if (name)
				continue;
			TDAutoDownloadSettings *settings = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(kind)];
			if (settings)
				customSettings[kind] = [settings jsonRepresentation];
		}
		[defaults setObject:customSettings forKey:TGSettingsSavedCustomSettingsKey];
		[defaults synchronize];
		for (NSString *kind in [TGAutoDownloadPresets networkKinds])
			[TGAutoDownloadPresets rememberPreset:@"low" forNetwork:kind];
		[TGSettingsService applyAutoDownloadPresetNamed:@"low"
										 toNetworks:[TGAutoDownloadPresets networkTypes]
											 completion:^(TDError *error) {
			if (error)
				reportFailure();
		}];
		return;
	}

	NSDictionary *saved = [defaults dictionaryForKey:TGSettingsSavedPresetsKey];
	NSDictionary *savedCustom = [defaults objectForKey:TGSettingsSavedCustomSettingsKey];
	[defaults synchronize];

	NSArray *kinds = [TGAutoDownloadPresets networkKinds];
	if (!kinds.count)
		return;

	__block NSInteger remaining = (NSInteger)kinds.count;
	__block BOOL anyFailed = NO;
	void (^finishOne)(TDError *) = ^(TDError *error) {
		if (error)
			anyFailed = YES;
		remaining--;
		if (remaining > 0)
			return;
		if (anyFailed)
			reportFailure();
	};

	for (NSString *kind in kinds) {
		TDAutoDownloadSettings *customSettings = TGAutoDownloadSettingsFromStored(savedCustom[kind]);
		NSString *presetName = saved[kind];
		TDNetworkType *type = TGAutoDownloadNetworkTypeNamed(kind);
		switch (TGDataSaverRestoreFor(customSettings, presetName)) {
			case TGDataSaverRestoreCustomSettings:
				[TGAutoDownloadPresets rememberPreset:nil forNetwork:kind];
				[TGSettingsService setAutoDownloadSettings:customSettings
												forNetwork:type
												completion:finishOne];
				break;
			case TGDataSaverRestorePreset:
				[TGAutoDownloadPresets rememberPreset:presetName forNetwork:kind];
				[TGSettingsService applyAutoDownloadPresetNamed:presetName
													toNetworks:@[ type ]
													completion:finishOne];
				break;
			case TGDataSaverRestoreUnsavedPreset:
				[TGAutoDownloadPresets rememberPreset:TGDataSaverUnsavedPresetName forNetwork:kind];
				[TGSettingsService applyAutoDownloadPresetNamed:TGDataSaverUnsavedPresetName
													toNetworks:@[ type ]
													completion:finishOne];
				break;
		}
	}
}

- (NSArray *)privacyRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *syncContacts = [TGTableRow switchRowWithIdentifier:@"privacy.sync_contacts"
		title:TGStr_Privacy_ContactsSync()
		on:[TGPreferences syncContactsEnabled]
		changed:^(BOOL on) {
			[TGPreferences setSyncContactsEnabled:on];
		}];
	TGTableRow *topPeers = [TGTableRow switchRowWithIdentifier:@"privacy.top_peers"
		title:TGStr_Privacy_TopPeers()
		on:!self.topChatsDisabled
		changed:^(BOOL on) {
			[TGSettingsService setOptionNamed:TGSettingsTopChatsOption
									   value:TGNetworkOptionBoolean(!on)
								  completion:^(__unused TDOk *ok, TDError *error) {
									  TGDataViewController *strongSelf = weakSelf;
									  if (error) {
										  TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
										  [strongSelf refreshScreen];
										  return;
									  }
									  strongSelf.topChatsDisabled = !on;
								  }];
		}];
	TGTableRow *linkPreviews = [TGTableRow switchRowWithIdentifier:@"privacy.secret_link_previews"
		title:TGStr_Privacy_SecretChatsLinkPreviews()
		on:[TGPreferences secretChatLinkPreviewsEnabled]
		changed:^(BOOL on) {
			[TGPreferences setSecretChatLinkPreviewsEnabled:on];
		}];
	TGTableRow *resetContacts = [TGTableRow destructiveRowWithIdentifier:@"privacy.reset_contacts"
		title:TGStr_Privacy_ContactsReset()
		enabled:YES
		action:^{
			[weakSelf confirmDeleteSyncedContacts];
		}];
	return @[
		[syncContacts styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO],
		[[topPeers styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] disabledWhen:!self.topChatsLoaded],
		[linkPreviews styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO],
		resetContacts
	];
}

- (NSArray *)archiveRows {
	NSArray *keys = TGDataArchiveKeys();
	NSArray *titles = TGDataArchiveTitles();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSString *key = keys[i];
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:[@"archive." stringByAppendingString:key]
			title:titles[i]
			on:[self.archive[key] boolValue]
			changed:^(BOOL on) {
				[weakSelf changeArchiveValue:on forKey:key];
			}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (void)changeArchiveValue:(BOOL)on forKey:(NSString *)key {
	static NSDictionary *flags = nil;
	if (!flags)
		flags = @{@"archiveUnknownSenders" : @(TGArchiveChatListFlagUnknownSenders),
			@"keepUnmutedArchived" : @(TGArchiveChatListFlagUnmutedChats),
			@"keepFoldersArchived" : @(TGArchiveChatListFlagFolderChats)};
	NSNumber *flag = flags[key];
	if (!flag)
		return;

	BOOL previous = [self.archive[key] boolValue];
	self.archive[key] = @(on);

	__weak typeof(self) weakSelf = self;
	void (^revert)(TDError *) = ^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.archive[key] = @(previous);
		[strongSelf refreshScreen];
	};
	[TGSettingsService setArchiveChatListFlag:(TGArchiveChatListFlag)flag.integerValue on:on completion:revert];
}

- (void)confirmClearDatabase {
	TGAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:TGStr_Cache_ClearCache()
				  message:TGStr_ClearCache_Description()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_WebSearch_RecentSectionClear(), nil];
	confirm.tag = 402;
	[confirm show];
}

- (void)confirmDeleteSyncedContacts {
	TGAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_Privacy_ContactsResetConfirmation()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Privacy_ContactsReset(), nil];
	confirm.tag = 408;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 402)
		[self confirmedClearLocalDatabase];
	else if (alertView.tag == 408)
		[self confirmedDeleteSyncedContacts];
}

- (void)confirmedClearLocalDatabase {
	[TGSettingsService clearLocalDatabaseWithCompletion:^(long long freed, TDError *error) {
		NSString *message = TGStorageClearResultText(freed, error);
		TGAlertView *alert = [[TGAlertView alloc]
				initWithTitle:TGStr_Cache_Title()
					  message:message
					 delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
	}];
}

- (void)confirmedDeleteSyncedContacts {
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		NSMutableArray *userIds = [NSMutableArray array];
		for (TDUser *user in users) {
			if (user.identifier != 0)
				[userIds addObject:@(user.identifier)];
		}
		[TGContactsService removeContacts:userIds completion:^(TDError *error) {
			[TGContactsService clearImportedContactsWithCompletion:nil];
		}];
	}];
}

@end
