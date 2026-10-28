#import "TGAutosaveViewController.h"
#import "TGAutosaveScreen.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TDAutosaveSettings.h"
#import "TDAutosaveSettingsException.h"
#import "TDAutosaveSettingsScope.h"
#import "TDError.h"
#import "TDScopeAutosaveSettings.h"

static const long long TGAutosaveDefaultMaxVideoBytes = 10 * 1024 * 1024;

@interface TGAutosaveViewController () <TGAutosaveScreenSource, UIAlertViewDelegate>

@property (nonatomic, strong) NSMutableDictionary<NSNumber *, TDScopeAutosaveSettings *> *autosave;
@property (nonatomic, strong) NSArray<TDAutosaveSettingsException *> *autosaveExceptions;
@property (nonatomic, assign) BOOL autosaveLoaded;
@property (nonatomic, assign) BOOL autosaveFailed;
@property (nonatomic, strong) NSMutableDictionary *chatTitles;

@end

@implementation TGAutosaveViewController

- (instancetype)init {
	__block __weak TGAutosaveViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAutosaveScreenBuild(source); } style:TGAutosaveScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_autosave = [NSMutableDictionary dictionary];
	_autosaveExceptions = @[];
	_chatTitles = [NSMutableDictionary dictionary];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadAutosavePage];
}

- (void)retryPressed {
	self.autosaveFailed = NO;
	[self refreshScreen];
	[self loadAutosavePage];
}

- (BOOL)isLoading {
	return !self.autosaveLoaded && !self.autosaveFailed;
}

- (void)loadAutosavePage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autosaveSettingsWithCompletion:^(TDAutosaveSettings *settings, TDError *error) {
		TGAutosaveViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!settings || !settings.privateChatSettings || !settings.groupSettings || !settings.channelSettings) {
			strongSelf.autosaveFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.autosaveFailed = NO;
		strongSelf.autosaveLoaded = YES;
		[strongSelf setSettings:settings.privateChatSettings
					   forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats];
		[strongSelf setSettings:settings.groupSettings
					   forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats];
		[strongSelf setSettings:settings.channelSettings
					   forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats];
		strongSelf.autosaveExceptions = settings.exceptions;
		[strongSelf loadTitlesForAutosaveExceptions];
		[strongSelf refreshScreen];
	}];
}

- (void)setSettings:(TDScopeAutosaveSettings *)settings forScope:(TDAutosaveSettingsScopeKind)scope {
	if (settings)
		self.autosave[@(scope)] = settings;
	else
		[self.autosave removeObjectForKey:@(scope)];
}

- (void)loadTitlesForAutosaveExceptions {
	__weak typeof(self) weakSelf = self;
	for (TDAutosaveSettingsException *exception in self.autosaveExceptions) {
		int64_t chatId = exception.chatId;
		if (!chatId || self.chatTitles[@(chatId)])
			continue;
		[TGSettingsService titleForChatId:chatId completion:^(NSString *title, TDError *error) {
			if (![title isKindOfClass:[NSString class]] || !title.length)
				return;
			weakSelf.chatTitles[@(chatId)] = title;
			[weakSelf refreshScreen];
		}];
	}
}

- (NSArray *)privateRows {
	return [self rowsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats];
}

- (NSArray *)groupRows {
	return [self rowsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats];
}

- (NSArray *)channelRows {
	return [self rowsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats];
}

- (NSArray *)rowsForScope:(TDAutosaveSettingsScopeKind)scope {
	TDScopeAutosaveSettings *settings = self.autosave[@(scope)];
	NSString *prefix = [NSString stringWithFormat:@"scope.%ld", (long)scope];
	__weak typeof(self) weakSelf = self;
	TGTableRow *photos = [[TGTableRow switchRowWithIdentifier:[prefix stringByAppendingString:@".photos"]
		title:TGStr_Cache_Photos()
		on:settings.autosavePhotos
		changed:^(BOOL on) {
			[weakSelf changeAutosave:on forScope:scope photos:YES];
		}] styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
	TGTableRow *videos = [[TGTableRow switchRowWithIdentifier:[prefix stringByAppendingString:@".videos"]
		title:TGStr_Cache_Videos()
		on:settings.autosaveVideos
		changed:^(BOOL on) {
			[weakSelf changeAutosave:on forScope:scope photos:NO];
		}] styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
	return @[ photos, videos ];
}

- (void)changeAutosave:(BOOL)on forScope:(TDAutosaveSettingsScopeKind)scope photos:(BOOL)changesPhotos {
	TDScopeAutosaveSettings *previous = self.autosave[@(scope)];
	BOOL photos = previous.autosavePhotos;
	BOOL videos = previous.autosaveVideos;
	if (changesPhotos)
		photos = on;
	else
		videos = on;
	long long maxVideo = previous.maxVideoFileSize;
	if (maxVideo <= 0)
		maxVideo = TGAutosaveDefaultMaxVideoBytes;

	TDScopeAutosaveSettings *updated = [[TDScopeAutosaveSettings alloc] initWithAutosavePhotos:photos
		autosaveVideos:videos
		maxVideoFileSize:maxVideo];
	[self setSettings:updated forScope:scope];

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAutosaveSettings:updated
								  forScope:scope
								completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf setSettings:previous forScope:scope];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotChangeAutosave()
					   seconds:2
					  onCommit:nil];
	}];
}

- (NSString *)exceptionsPlaceholderText {
	if (self.autosaveFailed)
		return TGStr_Stats_LoadFailed();
	if (!self.autosaveLoaded)
		return TGStr_Channel_NotificationLoading();
	return TGStr_Notifications_ExceptionsNone();
}

- (NSArray *)exceptionRows {
	if (!self.autosaveExceptions.count) {
		TGTableRow *row = [[TGTableRow actionRowWithIdentifier:@"exceptions.placeholder"
			title:[self exceptionsPlaceholderText]
			enabled:NO
			action:nil] withTitleTone:TGTableRowToneMuted];
		return @[ [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] ];
	}
	NSMutableArray *rows = [NSMutableArray array];
	for (TDAutosaveSettingsException *exception in self.autosaveExceptions) {
		TDScopeAutosaveSettings *settings = exception.settings;
		if (!settings)
			continue;
		int64_t chatId = exception.chatId;
		NSString *title = self.chatTitles[@(chatId)];
		NSMutableArray *parts = [NSMutableArray array];
		if (settings.autosavePhotos)
			[parts addObject:TGStr_Cache_Photos()];
		if (settings.autosaveVideos)
			[parts addObject:TGStr_Cache_Videos()];
		NSString *detail = parts.count
			? [parts componentsJoinedByString:@", "]
			: TGStr_Autosave_NothingSaved();
		NSString *identifier = [NSString stringWithFormat:@"exception.%lld", chatId];
		TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:identifier
			title:title.length ? title : TGStr_ChatList_UnnamedChat()
			subtitle:detail
			action:nil] styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		[rows addObject:row];
	}
	return rows;
}

- (void)confirmClearAutosaveExceptions {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_Autosave_DeleteAllExceptions()
				  message:TGStr_Notification_Exceptions_DeleteAllConfirmation()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Notification_Exceptions_DeleteAll(), nil];
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self confirmedClearAutosaveExceptions];
}

- (void)confirmedClearAutosaveExceptions {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService clearAutosaveExceptionsWithCompletion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish())
						   seconds:2
						  onCommit:nil];
			return;
		}
		strongSelf.autosaveExceptions = @[];
		[strongSelf refreshScreen];
	}];
}

@end
