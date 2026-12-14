#import "TGColourViewController.h"
#import "TGColourListBridge.h"
#import "TGColourModels.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSettingsService.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGAlertView.h"

static void TGColourComplain(NSString *message) {
	UIAlertView *alert =
		[[TGAlertView alloc] initWithTitle:nil
								   message:message
								  delegate:nil
						 cancelButtonTitle:TGStr_Common_OK()
						 otherButtonTitles:nil];
	[alert show];
}

@interface TGColourViewController () <TGColourListHandler>
@property (nonatomic, strong) TGColourListBridge *list;
@property (nonatomic, assign) NSInteger accentColorId;
@property (nonatomic, assign) NSInteger profileColorId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL settingBusy;
@property (nonatomic, strong) id catalogObserverToken;
@property (nonatomic, assign) int64_t chatId;
@end

@implementation TGColourViewController

- (instancetype)init {
	TGColourListBridge *list = [[TGColourListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_accentColorId = -1;
		_profileColorId = -1;
	}
	return self;
}

- (instancetype)initForChat:(int64_t)chatId {
	self = [self init];
	if (self)
		_chatId = chatId;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.catalogObserverToken = [TGAccentColorCatalogDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshListModels];
	}];
}

- (void)dealloc {
	if (self.catalogObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.catalogObserverToken];
}

- (NSArray *)accentModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSNumber *value in [TGSettingsService pickableAccentColorIds]) {
		NSInteger colorId = [value integerValue];
		NSInteger rgb = [[TGSettingsService rgbForAccentColorId:colorId] integerValue];
		[models addObject:@{
			@"identifier": [NSString stringWithFormat:@"accent.%ld", (long)colorId],
			@"colorId": @(colorId),
			@"rgb": @(rgb),
		}];
	}
	return models;
}

- (NSArray *)profileModels {
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:@{
		@"identifier": @"profile.none",
		@"colorId": @(-1),
		@"rgb": @(-1),
	}];
	for (NSNumber *value in [TGSettingsService pickableProfileAccentColorIds]) {
		NSInteger colorId = [value integerValue];
		NSArray *gradient = [TGSettingsService profileGradientForColorId:colorId];
		NSInteger rgb = [gradient.firstObject integerValue];
		[models addObject:@{
			@"identifier": [NSString stringWithFormat:@"profile.%ld", (long)colorId],
			@"colorId": @(colorId),
			@"rgb": @(rgb),
		}];
	}
	return models;
}

- (void)refreshListModels {
	self.list.accentRowsModels = [self accentModels];
	self.list.profileRowsModels = [self profileModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGColourModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	void (^apply)(BOOL, NSInteger, NSInteger) = ^(BOOL known, NSInteger colorId, NSInteger profileColorId) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (known) {
			strongSelf.accentColorId = colorId;
			strongSelf.profileColorId = profileColorId;
		}
		TGColourModels *container = [[TGColourModels alloc] init];
		container.accentRows = [strongSelf accentModels];
		container.profileRows = [strongSelf profileModels];
		completion(container, nil);
	};
	if (self.chatId)
		[TGSettingsService accentColorsForChat:self.chatId completion:^(TDChat *chat) {
			apply(chat != nil, chat.accentColorId, chat.profileAccentColorId);
		}];
	else
		[TGSettingsService myAccentColorsWithCompletion:^(TDUser *me) {
			apply(me != nil, me.accentColorId, me.profileAccentColorId);
		}];
}

- (NSString *)screenTitle {
	return self.chatId ? TGStr_NameColor_Title_Channel() : TGStr_NameColor_Title_Account();
}

- (NSString *)profileFooter {
	return self.chatId ? TGStr_Misc_ChatColourFooterBoosts() : TGStr_Misc_MyColourFooterPremium();
}

- (BOOL)isSelectedAccentRowsModel:(NSDictionary *)model {
	return [model[@"colorId"] integerValue] == self.accentColorId;
}

- (BOOL)isSelectedProfileRowsModel:(NSDictionary *)model {
	NSInteger colorId = [model[@"colorId"] integerValue];
	return colorId < 0 ? self.profileColorId < 0 : colorId == self.profileColorId;
}

- (void)selectAccentRowsModel:(NSDictionary *)model {
	[self selectAccentColorId:[model[@"colorId"] integerValue]];
}

- (void)selectProfileRowsModel:(NSDictionary *)model {
	[self selectProfileColorId:[model[@"colorId"] integerValue]];
}

- (void)selectAccentColorId:(NSInteger)colorId {
	if (!self.loaded || self.settingBusy)
		return;
	NSInteger previous = self.accentColorId;
	self.accentColorId = colorId;
	self.settingBusy = YES;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	void (^done)(BOOL) = ^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.settingBusy = NO;
		if (ok)
			return;
		strongSelf.accentColorId = previous;
		[strongSelf refreshScreen];
		TGColourComplain(strongSelf.chatId
			? TGStr_Misc_NameColourRejectedBoosts()
			: TGStr_Misc_NameColourRejectedPremium());
	};
	if (self.chatId)
		[TGSettingsService setChatAccentColorId:colorId backgroundCustomEmojiId:0
										forChat:self.chatId
									 completion:done];
	else
		[TGSettingsService setMyAccentColorId:colorId backgroundCustomEmojiId:0
								   completion:done];
}

- (void)selectProfileColorId:(NSInteger)colorId {
	if (!self.loaded || self.settingBusy)
		return;

	if (!self.chatId && colorId >= 0 && ![TGSettingsService isPremiumAccount]) {
		TGColourComplain(TGStr_Misc_ProfileColourRejectedPremium());
		return;
	}

	NSInteger previous = self.profileColorId;
	self.profileColorId = colorId;
	self.settingBusy = YES;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	void (^done)(BOOL) = ^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.settingBusy = NO;
		if (ok)
			return;
		strongSelf.profileColorId = previous;
		[strongSelf refreshScreen];
		TGColourComplain(strongSelf.chatId
			? TGStr_Misc_ProfileColourRejectedBoosts()
			: TGStr_Misc_ProfileColourRejectedPremium());
	};
	if (self.chatId)
		[TGSettingsService setChatProfileAccentColorId:colorId backgroundCustomEmojiId:0
											   forChat:self.chatId
											completion:done];
	else
		[TGSettingsService setMyProfileAccentColorId:colorId backgroundCustomEmojiId:0
										  completion:done];
}

@end
