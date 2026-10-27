#import "TGAutosaveViewController.h"
#import "TGAutosaveScreen.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@interface TGAutosaveViewController () <TGAutosaveScreenSource, UIAlertViewDelegate>

@property (nonatomic, strong) NSMutableDictionary *autosave;
@property (nonatomic, strong) NSArray *autosaveExceptions;
@property (nonatomic, assign) BOOL autosaveExceptionsLoaded;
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

- (void)loadAutosavePage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autosaveSettingsWithCompletion:^(NSDictionary *privateChats,
		NSDictionary *groups,
		NSDictionary *channels) {
		if ([privateChats isKindOfClass:[NSDictionary class]])
			weakSelf.autosave[@"private"] = privateChats;
		if ([groups isKindOfClass:[NSDictionary class]])
			weakSelf.autosave[@"groups"] = groups;
		if ([channels isKindOfClass:[NSDictionary class]])
			weakSelf.autosave[@"channels"] = channels;
		[weakSelf refreshScreen];
	}];
	[TGSettingsService autosaveExceptionsWithCompletion:^(NSArray *exceptions) {
		weakSelf.autosaveExceptions = [exceptions isKindOfClass:[NSArray class]]
			? exceptions
			: @[];
		weakSelf.autosaveExceptionsLoaded = YES;
		[weakSelf loadTitlesForAutosaveExceptions];
		[weakSelf refreshScreen];
	}];
}

- (void)loadTitlesForAutosaveExceptions {
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *entry in self.autosaveExceptions) {
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		int64_t chatId = [entry[@"chatId"] longLongValue];
		if (!chatId || self.chatTitles[@(chatId)])
			continue;
		[TGSettingsService titleForChatId:chatId completion:^(NSString *title) {
			if (![title isKindOfClass:[NSString class]] || !title.length)
				return;
			weakSelf.chatTitles[@(chatId)] = title;
			[weakSelf refreshScreen];
		}];
	}
}

- (NSArray *)privateRows {
	return [self rowsForScope:@"private"];
}

- (NSArray *)groupRows {
	return [self rowsForScope:@"groups"];
}

- (NSArray *)channelRows {
	return [self rowsForScope:@"channels"];
}

- (NSArray *)rowsForScope:(NSString *)scope {
	NSDictionary *settings = self.autosave[scope];
	__weak typeof(self) weakSelf = self;
	TGTableRow *photos = [[TGTableRow switchRowWithIdentifier:[scope stringByAppendingString:@".photos"]
		title:TGStr_Cache_Photos()
		on:[settings[@"photos"] boolValue]
		changed:^(BOOL on) {
			[weakSelf changeAutosave:on forScope:scope photos:YES];
		}] styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
	TGTableRow *videos = [[TGTableRow switchRowWithIdentifier:[scope stringByAppendingString:@".videos"]
		title:TGStr_Cache_Videos()
		on:[settings[@"videos"] boolValue]
		changed:^(BOOL on) {
			[weakSelf changeAutosave:on forScope:scope photos:NO];
		}] styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
	return @[ photos, videos ];
}

- (void)changeAutosave:(BOOL)on forScope:(NSString *)scope photos:(BOOL)changesPhotos {
	NSDictionary *settings = self.autosave[scope];
	BOOL photos = [settings[@"photos"] boolValue];
	BOOL videos = [settings[@"videos"] boolValue];
	long long maxVideo = [settings[@"maxVideoBytes"] longLongValue];
	if (maxVideo <= 0)
		maxVideo = 10 * 1024 * 1024;
	if (changesPhotos)
		photos = on;
	else
		videos = on;

	NSDictionary *previousSettings = self.autosave[scope];
	self.autosave[scope] = @{@"photos" : @(photos),
		@"videos" : @(videos),
		@"maxVideoBytes" : @(maxVideo)};

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAutosavePhotos:photos
								  videos:videos
						   maxVideoBytes:maxVideo
								forScope:scope
							  completion:^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (previousSettings)
			strongSelf.autosave[scope] = previousSettings;
		else
			[strongSelf.autosave removeObjectForKey:scope];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeAutosave()
						seconds:2
					   onCommit:nil];
	}];
}

- (NSArray *)exceptionRows {
	if (!self.autosaveExceptions.count) {
		NSString *text = self.autosaveExceptionsLoaded
			? TGStr_Notifications_ExceptionsNone()
			: TGStr_Channel_NotificationLoading();
		TGTableRow *row = [[TGTableRow actionRowWithIdentifier:@"exceptions.placeholder"
			title:text
			enabled:NO
			action:nil] withTitleTone:TGTableRowToneMuted];
		return @[ [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] ];
	}
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *entry in self.autosaveExceptions) {
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		int64_t chatId = [entry[@"chatId"] longLongValue];
		NSString *title = self.chatTitles[@(chatId)];
		NSMutableArray *parts = [NSMutableArray array];
		if ([entry[@"photos"] boolValue])
			[parts addObject:TGStr_Cache_Photos()];
		if ([entry[@"videos"] boolValue])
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
	[TGSettingsService clearAutosaveExceptionsWithCompletion:^(BOOL ok) {
		if (!ok)
			return;
		weakSelf.autosaveExceptions = @[];
		[weakSelf refreshScreen];
	}];
}

@end
