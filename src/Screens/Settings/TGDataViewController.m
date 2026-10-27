#import "TGDataViewController.h"
#import "TGDataScreen.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadViewController.h"
#import "TGAutosaveViewController.h"
#import "TGByteFormat.h"
#import "TGContactsService.h"
#import "TGDataUsageViewController.h"
#import "TGDevice.h"
#import "TGDeviceViewController.h"
#import "TGPreferenceFlags.h"
#import "TGSettingsService.h"
#import "TGSettingsDefaults.h"
#import "TGSnackbar.h"
#import "TGStorageViewController.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGWebBrowserSettingsViewController.h"

static NSString *const TGSettingsTopChatsOption = @"disable_top_chats";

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
	__block __weak TGDataViewController *source = nil;
	self = [super initWithBuilder:^{ return TGDataScreenBuild(source); } style:TGDataScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_archive = [NSMutableDictionary dictionary];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadDataPage];
}

- (void)loadDataPage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService archiveSettingsWithCompletion:^(NSDictionary *settings) {
		if ([settings isKindOfClass:[NSDictionary class]])
			[weakSelf.archive addEntriesFromDictionary:settings];
		[weakSelf refreshScreen];
	}];

	[TGSettingsService optionNamed:TGSettingsTopChatsOption completion:^(id value) {
		weakSelf.topChatsDisabled = [value boolValue];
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
	return [[NSUserDefaults standardUserDefaults] boolForKey:@"TGDataSaver"];
}

- (void)setDataSaver:(BOOL)enabled {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDataSaverEnabled:enabled completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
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
	[defaults setBool:on forKey:@"TGDataSaver"];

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
			NSDictionary *mirror = [TGSettingsService autoDownloadSettingsForNetworkType:kind];
			if ([mirror isKindOfClass:[NSDictionary class]] && mirror.count)
				customSettings[kind] = mirror;
		}
		[defaults setObject:customSettings forKey:TGSettingsSavedCustomSettingsKey];
		[defaults synchronize];
		for (NSString *kind in [TGAutoDownloadPresets networkKinds])
			[TGAutoDownloadPresets rememberPreset:@"low" forNetwork:kind];
		[TGSettingsService applyAutoDownloadPresetNamed:@"low"
										 toNetworkTypes:[TGAutoDownloadPresets networkKinds]
											 completion:^(BOOL ok) {
			if (!ok)
				reportFailure();
		}];
		return;
	}

	NSDictionary *saved = [defaults objectForKey:TGSettingsSavedPresetsKey];
	NSDictionary *savedCustom = [defaults objectForKey:TGSettingsSavedCustomSettingsKey];
	[defaults synchronize];

	NSArray *kinds = [TGAutoDownloadPresets networkKinds];
	if (!kinds.count)
		return;

	__block NSInteger remaining = (NSInteger)kinds.count;
	__block BOOL anyFailed = NO;
	void (^finishOne)(BOOL) = ^(BOOL ok) {
		if (!ok)
			anyFailed = YES;
		remaining--;
		if (remaining > 0)
			return;
		if (anyFailed)
			reportFailure();
	};

	for (NSString *kind in kinds) {
		NSDictionary *customSettings = ([savedCustom isKindOfClass:[NSDictionary class]] && [savedCustom[kind] isKindOfClass:[NSDictionary class]])
			? savedCustom[kind]
			: nil;
		if (customSettings) {
			[TGAutoDownloadPresets rememberPreset:nil forNetwork:kind];
			[TGSettingsService setAutoDownloadSettings:customSettings
										 forNetworkType:kind
											 completion:finishOne];
			continue;
		}
		NSString *name = ([saved isKindOfClass:[NSDictionary class]] && [saved[kind] isKindOfClass:[NSString class]])
			? saved[kind]
			: @"high";
		[TGAutoDownloadPresets rememberPreset:name forNetwork:kind];
		[TGSettingsService applyAutoDownloadPresetNamed:name
										 toNetworkTypes:@[ kind ]
											 completion:finishOne];
	}
}

- (NSArray *)privacyRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *syncContacts = [TGTableRow switchRowWithIdentifier:@"privacy.sync_contacts"
		title:TGStr_Privacy_ContactsSync()
		on:[TGPreferenceFlags syncContactsEnabled]
		changed:^(BOOL on) {
			[TGPreferenceFlags setSyncContactsEnabled:on];
		}];
	TGTableRow *topPeers = [TGTableRow switchRowWithIdentifier:@"privacy.top_peers"
		title:TGStr_Privacy_TopPeers()
		on:!self.topChatsDisabled
		changed:^(BOOL on) {
			weakSelf.topChatsDisabled = !on;
			[TGSettingsService setOptionNamed:TGSettingsTopChatsOption
										value:@(weakSelf.topChatsDisabled)
									isBoolean:YES];
		}];
	TGTableRow *linkPreviews = [TGTableRow switchRowWithIdentifier:@"privacy.secret_link_previews"
		title:TGStr_Privacy_SecretChatsLinkPreviews()
		on:[TGPreferenceFlags secretChatLinkPreviewsEnabled]
		changed:^(BOOL on) {
			[TGPreferenceFlags setSecretChatLinkPreviewsEnabled:on];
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
	static NSDictionary *serverKeys = nil;
	if (!serverKeys)
		serverKeys = @{@"archiveUnknownSenders" : @"archiveAndMuteNewChatsFromUnknownUsers",
			@"keepUnmutedArchived" : @"keepUnmutedChatsArchived",
			@"keepFoldersArchived" : @"keepChatsFromFoldersArchived"};

	BOOL previous = [self.archive[key] boolValue];
	self.archive[key] = @(on);

	__weak typeof(self) weakSelf = self;
	void (^revert)(BOOL) = ^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.archive[key] = @(previous);
		[strongSelf refreshScreen];
	};
	[TGSettingsService updateArchiveChatListSettings:@{serverKeys[key] : @(on)} completion:revert];
}

- (void)confirmClearDatabase {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_Cache_ClearCache()
				  message:TGStr_ClearCache_Description()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_WebSearch_RecentSectionClear(), nil];
	confirm.tag = 402;
	[confirm show];
}

- (void)confirmDeleteSyncedContacts {
	UIAlertView *confirm = [[UIAlertView alloc]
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
	[TGSettingsService clearLocalDatabaseWithCompletion:^(long long freed) {
		NSString *message = freed > 0
			? TGStr_ClearCache_Success(TGMediaFormatBytes(freed), [TGDevice modelName] ?: @"device")
			: TGStr_Storage_NothingToClear();
		UIAlertView *alert = [[UIAlertView alloc]
				initWithTitle:TGStr_Cache_Title()
					  message:message
					 delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
	}];
}

- (void)confirmedDeleteSyncedContacts {
	[TGContactsService contactsWithCompletion:^(NSArray *users) {
		NSMutableArray *userIds = [NSMutableArray array];
		for (NSDictionary *user in users) {
			NSNumber *userId = user[@"id"];
			if ([userId isKindOfClass:NSNumber.class] && [userId longLongValue] != 0)
				[userIds addObject:userId];
		}
		[TGContactsService removeContacts:userIds completion:^(BOOL ok) {
			[TGContactsService clearImportedContactsWithCompletion:nil];
		}];
	}];
}

@end
