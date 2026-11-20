#import "TDLib.h"
#import "TGComplaintAlert.h"
#import "TGFriendlyError.h"
#import "TGDataViewController.h"
#import "TGNetworkDerivation.h"
#import "TGDataListBridge.h"
#import "TGDataRowModel.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGAutoDownloadViewController.h"
#import "TGAutosaveViewController.h"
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
#import "TGWebBrowserSettingsViewController.h"
#import "TGAlertView.h"

static NSString *const TGSettingsTopChatsOption = @"disable_top_chats";

static NSString *const TGDataPrivacySyncContacts = @"privacy.sync_contacts";
static NSString *const TGDataPrivacyTopPeers = @"privacy.top_peers";
static NSString *const TGDataPrivacyLinkPreviews = @"privacy.secret_link_previews";
static NSString *const TGDataPrivacyResetContacts = @"privacy.reset_contacts";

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

@interface TGDataViewController () <TGDataListHandler>

@property (nonatomic, strong) TGDataListBridge *list;
@property (nonatomic, strong) NSMutableDictionary *archive;
@property (nonatomic, assign) BOOL topChatsDisabled;
@property (nonatomic, assign) BOOL topChatsLoaded;

@end

@implementation TGDataViewController

- (instancetype)init {
	TGDataListBridge *list = [[TGDataListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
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
		[weakSelf reloadModelsAndRefresh];
	}];

	[TGSettingsService optionNamed:TGSettingsTopChatsOption completion:^(TDOptionValue *value, TDError *error) {
		if (error)
			return;
		weakSelf.topChatsDisabled = [TGNetworkOptionNumber(value) boolValue];
		weakSelf.topChatsLoaded = YES;
		[weakSelf reloadModelsAndRefresh];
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

- (TGDataRowModel *)rowWithIdentifier:(NSString *)identifier title:(NSString *)title on:(BOOL)on {
	TGDataRowModel *row = [[TGDataRowModel alloc] init];
	row.identifier = identifier;
	row.title = title;
	row.on = on;
	return row;
}

- (NSArray *)privacyModels {
	TGDataRowModel *syncContacts = [self rowWithIdentifier:TGDataPrivacySyncContacts
		title:TGStr_Privacy_ContactsSync()
		on:[TGPreferences syncContactsEnabled]];
	syncContacts.isSwitch = YES;
	TGDataRowModel *topPeers = [self rowWithIdentifier:TGDataPrivacyTopPeers
		title:TGStr_Privacy_TopPeers()
		on:!self.topChatsDisabled];
	topPeers.isTopPeers = YES;
	TGDataRowModel *linkPreviews = [self rowWithIdentifier:TGDataPrivacyLinkPreviews
		title:TGStr_Privacy_SecretChatsLinkPreviews()
		on:[TGPreferences secretChatLinkPreviewsEnabled]];
	linkPreviews.isSwitch = YES;
	TGDataRowModel *resetContacts = [self rowWithIdentifier:TGDataPrivacyResetContacts
		title:TGStr_Privacy_ContactsReset()
		on:NO];
	resetContacts.isReset = YES;
	return @[ syncContacts, topPeers, linkPreviews, resetContacts ];
}

- (NSArray *)archiveModels {
	NSArray *keys = TGDataArchiveKeys();
	NSArray *titles = TGDataArchiveTitles();
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:keys.count];
	for (NSUInteger i = 0; i < keys.count; i++)
		[rows addObject:[self rowWithIdentifier:keys[i] title:titles[i] on:[self.archive[keys[i]] boolValue]]];
	return rows;
}

- (void)reloadModelsAndRefresh {
	self.list.privacyRowsModels = [self privacyModels];
	self.list.archiveRowsModels = [self archiveModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	completion(@{ @"privacyRows": [self privacyModels], @"archiveRows": [self archiveModels] }, nil);
}

- (void)setPrivacyRowsModel:(TGDataRowModel *)model on:(BOOL)on {
	NSString *identifier = model.identifier;
	if ([identifier isEqualToString:TGDataPrivacySyncContacts]) {
		[TGPreferences setSyncContactsEnabled:on];
		[self reloadModelsAndRefresh];
		return;
	}
	if ([identifier isEqualToString:TGDataPrivacyLinkPreviews]) {
		[TGPreferences setSecretChatLinkPreviewsEnabled:on];
		[self reloadModelsAndRefresh];
		return;
	}
	if (![identifier isEqualToString:TGDataPrivacyTopPeers])
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setOptionNamed:TGSettingsTopChatsOption
							   value:TGNetworkOptionBoolean(!on)
						  completion:^(__unused TDOk *ok, TDError *error) {
		TGDataViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			[strongSelf reloadModelsAndRefresh];
			return;
		}
		strongSelf.topChatsDisabled = !on;
	}];
}

- (void)setArchiveRowsModel:(TGDataRowModel *)model on:(BOOL)on {
	[self changeArchiveValue:on forKey:model.identifier];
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
		[strongSelf reloadModelsAndRefresh];
	};
	[TGSettingsService setArchiveChatListFlag:(TGArchiveChatListFlag)flag.integerValue on:on completion:revert];
}

- (void)clearDatabaseWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService clearLocalDatabaseWithCompletion:^(long long freed, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(error == nil);
			return;
		}
		NSString *message = TGStorageClearResultText(freed, error);
		TGAlertView *alert = [[TGAlertView alloc]
				initWithTitle:TGStr_Cache_Title()
					  message:message
					 delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
		if (completion)
			completion(error == nil);
	}];
}

- (void)deleteSyncedContactsWithCompletion:(void (^)(BOOL success))completion {
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		NSMutableArray *userIds = [NSMutableArray array];
		for (TDUser *user in users) {
			if (user.identifier != 0)
				[userIds addObject:@(user.identifier)];
		}
		[TGContactsService removeContacts:userIds completion:^(TDError *error) {
			[TGContactsService clearImportedContactsWithCompletion:nil];
		}];
		if (completion)
			completion(error == nil);
	}];
}

@end
