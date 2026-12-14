#import "TGAutosaveViewController.h"
#import "TGAutosaveListBridge.h"
#import "TGAutosaveModels.h"
#import "TGAutosaveFields.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGAlertView.h"

static const long long TGAutosaveDefaultMaxVideoBytes = 10 * 1024 * 1024;

@interface TGAutosaveViewController () <TGAutosaveListHandler, UIAlertViewDelegate>
@property (nonatomic, strong) TGAutosaveListBridge *list;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, TDScopeAutosaveSettings *> *autosave;
@property (nonatomic, strong) NSArray<TDAutosaveSettingsException *> *autosaveExceptions;
@property (nonatomic, assign) BOOL autosaveLoaded;
@property (nonatomic, assign) BOOL autosaveFailed;
@property (nonatomic, strong) NSMutableDictionary *chatTitles;
@end

@implementation TGAutosaveViewController

- (instancetype)init {
	TGAutosaveListBridge *list = [[TGAutosaveListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_autosave = [NSMutableDictionary dictionary];
	_autosaveExceptions = @[];
	_chatTitles = [NSMutableDictionary dictionary];
	return self;
}

- (void)retryPressed {
	self.autosaveFailed = NO;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)isLoading {
	return !self.autosaveLoaded && !self.autosaveFailed;
}

- (BOOL)autosaveFailed {
	return _autosaveFailed;
}

#pragma mark - data

- (void)loadModelsWithCompletion:(void (^)(TGAutosaveModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autosaveSettingsWithCompletion:^(TDAutosaveSettings *settings, TDError *error) {
		TGAutosaveViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!settings || !settings.privateChatSettings || !settings.groupSettings || !settings.channelSettings) {
			strongSelf.autosaveFailed = YES;
			TGAutosaveModels *container = [[TGAutosaveModels alloc] init];
			NSDictionary *models = [strongSelf modelsByList];
			container.privateRows = models[@"privateRows"];
			container.groupRows = models[@"groupRows"];
			container.channelRows = models[@"channelRows"];
			container.exceptionRows = models[@"exceptionRows"];
			completion(container, nil);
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
		TGAutosaveModels *container = [[TGAutosaveModels alloc] init];
		NSDictionary *models = [strongSelf modelsByList];
		container.privateRows = models[@"privateRows"];
		container.groupRows = models[@"groupRows"];
		container.channelRows = models[@"channelRows"];
		container.exceptionRows = models[@"exceptionRows"];
		completion(container, nil);
		[strongSelf loadTitlesForAutosaveExceptions];
	}];
}

- (void)setSettings:(TDScopeAutosaveSettings *)settings forScope:(TDAutosaveSettingsScopeKind)scope {
	if (settings)
		self.autosave[@(scope)] = settings;
	else
		[self.autosave removeObjectForKey:@(scope)];
}

- (NSDictionary *)scopeModelWithIdentifier:(NSString *)identifier title:(NSString *)title on:(BOOL)on scope:(TDAutosaveSettingsScopeKind)scope photos:(BOOL)photos {
	return @{@"identifier": identifier,
		@"title": title,
		@"detail": @"",
		@"on": @(on),
		@"scope": @(scope),
		@"photos": @(photos),
		@"isPlaceholder": @NO,
		@"isException": @NO};
}

- (NSArray *)scopeModelsForScope:(TDAutosaveSettingsScopeKind)scope {
	TDScopeAutosaveSettings *settings = self.autosave[@(scope)];
	NSString *prefix = [NSString stringWithFormat:@"scope.%ld", (long)scope];
	return @[
		[self scopeModelWithIdentifier:[prefix stringByAppendingString:@".photos"] title:TGStr_Cache_Photos() on:settings.autosavePhotos scope:scope photos:YES],
		[self scopeModelWithIdentifier:[prefix stringByAppendingString:@".videos"] title:TGStr_Cache_Videos() on:settings.autosaveVideos scope:scope photos:NO],
	];
}

- (NSString *)exceptionsPlaceholderText {
	if (self.autosaveFailed)
		return TGStr_Stats_LoadFailed();
	if (!self.autosaveLoaded)
		return TGStr_Channel_NotificationLoading();
	return TGStr_Notifications_ExceptionsNone();
}

- (NSArray *)exceptionModels {
	if (!self.autosaveExceptions.count)
		return @[@{@"identifier": @"exceptions.placeholder",
			@"title": [self exceptionsPlaceholderText],
			@"detail": @"",
			@"on": @NO,
			@"isPlaceholder": @YES,
			@"isException": @NO}];

	NSMutableArray *models = [NSMutableArray array];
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
		[models addObject:@{@"identifier": [NSString stringWithFormat:@"exception.%lld", chatId],
			@"title": title.length ? title : TGStr_ChatList_UnnamedChat(),
			@"detail": detail,
			@"on": @NO,
			@"isPlaceholder": @NO,
			@"isException": @YES}];
	}
	return models;
}

- (NSDictionary *)modelsByList {
	return @{
		@"privateRows": [self scopeModelsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats],
		@"groupRows": [self scopeModelsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats],
		@"channelRows": [self scopeModelsForScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats],
		@"exceptionRows": [self exceptionModels],
	};
}

- (void)refreshListModels {
	NSDictionary *models = [self modelsByList];
	self.list.privateRowsModels = models[@"privateRows"];
	self.list.groupRowsModels = models[@"groupRows"];
	self.list.channelRowsModels = models[@"channelRows"];
	self.list.exceptionRowsModels = models[@"exceptionRows"];
	[self refreshScreen];
}

- (void)loadTitlesForAutosaveExceptions {
	__weak typeof(self) weakSelf = self;
	for (TDAutosaveSettingsException *exception in self.autosaveExceptions) {
		int64_t chatId = exception.chatId;
		if (!chatId || self.chatTitles[@(chatId)])
			continue;
		[TGChatService titleForChatId:chatId completion:^(NSString *title, TDError *error) {
			if (![title isKindOfClass:[NSString class]] || !title.length)
				return;
			weakSelf.chatTitles[@(chatId)] = title;
			[weakSelf refreshListModels];
		}];
	}
}

#pragma mark - toggles

- (void)setPrivateRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self changeAutosave:on forScope:[model[@"scope"] integerValue] photos:[model[@"photos"] boolValue]];
}

- (void)setGroupRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self changeAutosave:on forScope:[model[@"scope"] integerValue] photos:[model[@"photos"] boolValue]];
}

- (void)setChannelRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self changeAutosave:on forScope:[model[@"scope"] integerValue] photos:[model[@"photos"] boolValue]];
}

- (void)setExceptionRowsModel:(NSDictionary *)model on:(BOOL)on {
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
		[strongSelf refreshListModels];
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotChangeAutosave()
					   seconds:2
					  onCommit:nil];
	}];
}

#pragma mark - clear exceptions

- (void)confirmClearAutosaveExceptions {
	TGAlertView *confirm = [[TGAlertView alloc]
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
		[strongSelf refreshListModels];
	}];
}

@end
