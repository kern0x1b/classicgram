#import "TGPremiumViewController.h"
#import "TGNotificationCatalog.h"
#import "TGPremiumOverviewListBridge.h"
#import "TGPremiumOverviewModels.h"
#import "TGPremiumRow.h"
#import "TGPremiumViewControllerInternal.h"
#import "TDError.h"
#import "TGSnackbar.h"
#import "TGPremiumGiftCode.h"
#import "TGPremiumListViewController.h"
#import "TGDateUtils.h"
#import "TGFriendlyError.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGIcons.h"
#import "TGHexColour.h"
#import "TGClient+Premium.h"
#import "TGFileDownloadService.h"
#import "TGPremiumService.h"
#import "TGClient+Network.h"
#import "TGPremiumDerivation.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGSettingsService.h"

static const CGFloat kPremiumHeaderHeight = 86.0f;

NSString *TGPremiumDateText(id value) {
	if (![value isKindOfClass:[NSNumber class]] || [value doubleValue] <= 0)
		return @"";
	return [TGDateUtils stringForFullDate:(int)[value doubleValue]];
}

@interface TGPremiumViewController () <TGPremiumOverviewListHandler>
@property (nonatomic, strong) TDPremiumState *premiumState;
@property (nonatomic, strong) TDOptionValueInteger *uploadLimit;
@property (nonatomic, strong) TDOptionValueInteger *starCount;
@property (nonatomic, strong) NSArray *limits;
@property (nonatomic, strong) NSArray *features;
@property (nonatomic, strong) NSArray *slots;
@property (nonatomic, assign) BOOL subscriptionLoaded;
@property (nonatomic, assign) BOOL optionsLoaded;
@property (nonatomic, assign) BOOL slotsLoaded;
@property (nonatomic, assign) NSInteger trialRemaining;
@property (nonatomic, assign) NSInteger trialWeekly;
@property (nonatomic, assign) NSTimeInterval trialCooldownUntil;
@property (nonatomic, assign) BOOL trialKnown;
@property (nonatomic, strong) id trialObserverToken;
@property (nonatomic, strong) UILabel *headerStatusLabel;
@property (nonatomic, strong) UIImageView *headerBadgeView;
@property (nonatomic, assign) BOOL stickerShown;
@property (nonatomic, strong) TGPremiumOverviewListBridge *list;
@end

@implementation TGPremiumViewController

- (instancetype)init {
	TGPremiumOverviewListBridge *list = [[TGPremiumOverviewListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_limits = @[];
	_features = @[];
	_slots = @[];
	_trialRemaining = -1;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self buildHeader];
	[self load];
}

- (void)refreshScreen {
	self.list.accountRowsModels = [self accountModels];
	self.list.limitRowsModels = [self limitModels];
	self.list.featureRowsModels = [self featureModels];
	self.list.boostRowsModels = [self boostModels];
	self.list.giftCodeRowsModels = [self giftCodeModels];
	[super refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGPremiumOverviewModels *container, NSError *error))completion {
	TGPremiumOverviewModels *container = [[TGPremiumOverviewModels alloc] init];
	container.accountRows = [self accountModels];
	container.limitRows = [self limitModels];
	container.featureRows = [self featureModels];
	container.boostRows = [self boostModels];
	container.giftCodeRows = [self giftCodeModels];
	completion(container, nil);
}

- (void)dealloc {
	if (self.trialObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.trialObserverToken];
}

#pragma mark - header

- (void)buildHeader {
	CGFloat width = self.view.bounds.size.width ?: [UIScreen mainScreen].bounds.size.width;
	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, kPremiumHeaderHeight)];
	header.backgroundColor = [UIColor clearColor];
	header.autoresizingMask = UIViewAutoresizingFlexibleWidth;

	UIImageView *badge = [[UIImageView alloc] initWithFrame:CGRectMake(9, 14, 70, 70)];
	badge.image = [TGIcons avatarWithInitials:@"★" size:70 colourId:2];
	badge.layer.cornerRadius = 10.0f;
	badge.clipsToBounds = YES;
	[header addSubview:badge];
	self.headerBadgeView = badge;

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(94, 24, width - 94 - 9, 24)];
	title.text = TGStr_Settings_Premium();
	title.font = [UIFont boldSystemFontOfSize:19];
	title.backgroundColor = [UIColor clearColor];
	title.textColor = TGColourFromHex(0x222932);
	title.shadowColor = [UIColor colorWithRed:0xed / 255.0f green:0xf0 / 255.0f
										 blue:0xf5 / 255.0f
										alpha:0.28f];
	title.shadowOffset = CGSizeMake(0, 1);
	title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[header addSubview:title];

	UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(94, 52, width - 94 - 9, 24)];
	status.text = TGStr_Premium_StatusChecking();
	status.font = [UIFont systemFontOfSize:14];
	status.backgroundColor = [UIColor clearColor];
	status.textColor = TGColourFromHex(0x6d7d90);
	status.shadowColor = title.shadowColor;
	status.shadowOffset = CGSizeMake(0, 1);
	status.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[header addSubview:status];
	self.headerStatusLabel = status;

	self.tableView.tableHeaderView = header;
	[self refreshHeader];
}

- (void)refreshHeader {
	if (!self.headerStatusLabel)
		return;

	BOOL active = [TGSettingsService isPremiumAccount];
	NSString *line = nil;

	if (self.premiumState) {
		if (active)
			line = TGStr_Stars_Subscription_Active();
	} else if (!self.subscriptionLoaded) {
		line = TGStr_Premium_StatusChecking();
	}

	if (!line.length)
		line = active ? TGStr_Premium_ActiveOnThisAccount() : TGStr_Premium_NotActiveOnThisAccount();
	self.headerStatusLabel.text = line;
	if (!self.stickerShown) {
		int64_t colourId = active ? 2 : 6;
		self.headerBadgeView.image = [TGIcons avatarWithInitials:@"★" size:70 colourId:colourId];
	}
}

#pragma mark - loading

- (void)load {
	__weak typeof(self) weakSelf = self;

	[TGPremiumService premiumStateWithCompletion:^(TDPremiumState *state, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.premiumState = error == nil ? state : nil;
		weakSelf.subscriptionLoaded = YES;
		[weakSelf refreshHeader];
		[weakSelf refreshScreen];
	}];

	[TGPremiumService premiumUploadLimitAndStarCountWithCompletion:^(TDOptionValueInteger *uploadLimit, TDOptionValueInteger *starCount, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.uploadLimit = uploadLimit;
		weakSelf.starCount = starCount;
		weakSelf.optionsLoaded = YES;
		[weakSelf refreshScreen];
	}];

	[TGPremiumService premiumLimitsWithCompletion:^(NSArray<TDPremiumLimit *> *limits, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.limits = error == nil ? limits : @[];
		[weakSelf refreshScreen];
	}];

	[TGPremiumService premiumFeaturesWithCompletion:^(NSArray<TDPremiumFeature *> *features, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.features = error == nil ? features : @[];
		[weakSelf refreshScreen];
	}];

	if (!self.stickerShown)
		[self loadHeaderSticker];

	[self loadTranscriptionTrial];

	[TGPremiumService availableBoostSlotsWithCompletion:^(TDChatBoostSlots *result, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.slots = error == nil ? result.slots : @[];
		weakSelf.slotsLoaded = YES;
		[weakSelf refreshScreen];
	}];
}

- (void)showLoadFailure:(TDError *)error {
	[TGSnackbar showInView:self.view
					  text:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())
				   seconds:2
				  onCommit:nil];
}

- (void)loadHeaderSticker {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService premiumInfoStickerWithMonthCount:0 completion:^(TDSticker *sticker, TDError *error) {
		if (error != nil)
			return;
		long long fileId = sticker.thumbnail.file.identifier;
		if (fileId <= 0)
			fileId = sticker.sticker.identifier;
		if (fileId <= 0)
			return;
		[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
			if (!path.length || !weakSelf)
				return;
			CGFloat badgePixels = weakSelf.headerBadgeView.bounds.size.height * [UIScreen mainScreen].scale;
			if (badgePixels < 1.0f)
				badgePixels = 160.0f;
			dispatch_async(TGImageDecodeQueue(), ^{
				UIImage *image = nil;
				@autoreleasepool {
					image = TGDecodeThumbnail(path, badgePixels);
				}
				if (!image)
					return;
				dispatch_async(dispatch_get_main_queue(), ^{
					if (!weakSelf)
						return;
					weakSelf.stickerShown = YES;
					weakSelf.headerBadgeView.contentMode = UIViewContentModeScaleAspectFit;
					weakSelf.headerBadgeView.image = image;
				});
			});
		}];
	}];
}

- (void)loadTranscriptionTrial {
	[self applyTranscriptionTrialState];

	if (self.trialObserverToken)
		return;

	__weak typeof(self) weakSelf = self;
	self.trialObserverToken = [TGSpeechRecognitionTrialDidChange observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf applyTranscriptionTrialState];
		[strongSelf refreshScreen];
	}];
}

- (void)applyTranscriptionTrialState {
	TGClient *client = [TGClient shared];
	self.trialKnown = client.speechRecognitionTrialKnown;
	self.trialWeekly = client.speechRecognitionTrialWeeklyCount;
	self.trialRemaining = client.speechRecognitionTrialLeftCount;
	self.trialCooldownUntil = client.speechRecognitionTrialNextResetDate;
}

- (BOOL)showsTranscriptionRow {
	return self.trialKnown && self.trialWeekly > 0;
}

- (NSString *)transcriptionTrialText {
	if ([TGSettingsService isPremiumAccount])
		return TGStr_PeerInfo_Gifts_Unlimited();

	NSInteger left = self.trialRemaining < 0 ? 0 : self.trialRemaining;
	if (left > 0) {
		if (self.trialWeekly > 0)
			return TGStr_Premium_LeftOfWeeklyLimit([@(left) stringValue], [@(self.trialWeekly) stringValue]);
		return TGStr_Premium_TrialUsesLeft(left);
	}

	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	if (self.trialCooldownUntil > now) {
		return TGStr_Premium_ResetsAt([TGDateUtils stringForDateAndTime:(int)self.trialCooldownUntil]);
	}
	return TGStr_Premium_NoneLeft();
}

- (void)reloadTapped {
	self.subscriptionLoaded = NO;
	self.optionsLoaded = NO;
	self.slotsLoaded = NO;
	[self refreshScreen];
	[self load];
}

#pragma mark - rows

- (TGPremiumRow *)loadingModel {
	TGPremiumRow *row = [[TGPremiumRow alloc] init];
	row.title = TGStr_Channel_NotificationLoading();
	row.detail = @"";
	row.isLoading = YES;
	return row;
}

- (NSString *)formattedNumber:(NSNumber *)value {
	if (![value isKindOfClass:[NSNumber class]])
		return @"-";
	long long raw = [value longLongValue];
	if (raw >= 1000) {
		static NSNumberFormatter *formatter = nil;
		if (!formatter) {
			formatter = [[NSNumberFormatter alloc] init];
			formatter.numberStyle = NSNumberFormatterDecimalStyle;
		}
		NSString *text = [formatter stringFromNumber:@(raw)];
		if (text.length)
			return text;
	}
	return [NSString stringWithFormat:@"%lld", raw];
}

- (NSString *)formattedSize:(long long)bytes {
	if (bytes <= 0)
		return @"-";
	double mb = bytes / (1024.0 * 1024.0);
	if (mb >= 1024.0)
		return [NSString stringWithFormat:@"%.0f GB", mb / 1024.0];
	return [NSString stringWithFormat:@"%.0f MB", mb];
}

- (BOOL)featureIsSupported:(TDPremiumFeature *)feature {
	return TGPremiumFeatureSupported(TGPremiumFeatureTag(feature));
}

- (TGPremiumRow *)plainValueModelWithTitle:(NSString *)title detail:(NSString *)detail {
	TGPremiumRow *row = [[TGPremiumRow alloc] init];
	row.title = title;
	row.detail = detail;
	row.isPlainValue = YES;
	return row;
}

- (TGPremiumRow *)actionValueModelWithTitle:(NSString *)title detail:(NSString *)detail payload:(id)payload {
	TGPremiumRow *row = [[TGPremiumRow alloc] init];
	row.title = title;
	row.detail = detail;
	row.isActionValue = YES;
	row.payload = payload;
	return row;
}

- (NSArray *)accountModels {
	if (!self.optionsLoaded)
		return @[[self loadingModel]];
	NSString *state = [TGSettingsService isPremiumAccount]
		? TGStr_Stars_Subscription_Active()
		: TGStr_PrivacySettings_PasscodeOff();
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[self plainValueModelWithTitle:TGStr_Premium_Premium() detail:state]];
	[rows addObject:[self plainValueModelWithTitle:TGStr_Premium_FasterSpeed() detail:state]];
	[rows addObject:[self plainValueModelWithTitle:TGStr_Premium_UploadSize()
		detail:self.uploadLimit ? [self formattedSize:self.uploadLimit.value] : @"-"]];
	[rows addObject:[self plainValueModelWithTitle:TGStr_PeerInfo_BotBalance_Stars()
		detail:[self formattedNumber:self.starCount ? @(self.starCount.value) : nil]]];
	if ([self showsTranscriptionRow])
		[rows addObject:[self plainValueModelWithTitle:TGStr_Premium_VoiceToText() detail:[self transcriptionTrialText]]];
	return rows;
}

- (NSArray *)limitModels {
	if (!self.limits.count)
		return @[[self loadingModel]];
	NSMutableArray *rows = [NSMutableArray array];
	for (TDPremiumLimit *limit in self.limits) {
		NSString *tag = TGPremiumLimitTag(limit);
		NSString *title = TGPremiumLimitTitle(tag);
		NSString *name = title.length ? title : tag;
		NSString *comparison = [NSString stringWithFormat:@"%@ → %@",
			[self formattedNumber:@(limit.defaultValue)],
			[self formattedNumber:@(limit.premiumValue)]];
		[rows addObject:[self actionValueModelWithTitle:name detail:comparison payload:limit]];
	}
	return rows;
}

- (NSArray *)featureModels {
	if (!self.features.count)
		return @[[self loadingModel]];
	NSMutableArray *rows = [NSMutableArray array];
	for (TDPremiumFeature *feature in self.features) {
		NSString *tag = TGPremiumFeatureTag(feature);
		NSString *title = TGPremiumFeatureTitle(tag);
		NSString *name = title.length ? title : tag;
		if (![self featureIsSupported:feature]) {
			TGPremiumRow *row = [[TGPremiumRow alloc] init];
			row.title = name;
			row.detail = TGStr_Premium_NotAvailableInThisClient();
			row.isDisabledSubtitle = YES;
			[rows addObject:row];
			continue;
		}
		TGPremiumRow *row = [[TGPremiumRow alloc] init];
		row.title = name;
		row.detail = TGPremiumFeatureSubtitle(tag);
		row.isActionSubtitle = YES;
		row.payload = feature;
		[rows addObject:row];
	}
	TGPremiumRow *business = [[TGPremiumRow alloc] init];
	business.title = TGStr_Premium_Business();
	business.detail = @"";
	business.isDisclosure = YES;
	business.action = @"business";
	[rows addObject:business];
	return rows;
}

- (NSArray *)boostModels {
	if (!self.slotsLoaded)
		return @[[self loadingModel]];
	NSInteger free = 0;
	for (TDChatBoostSlot *slot in self.slots) {
		if (slot.currentlyBoostedChatId == 0)
			free++;
	}
	NSString *slotText = self.slots.count
		? TGStr_Premium_FreeOfTotal([@(free) stringValue], [@(self.slots.count) stringValue])
		: TGStr_GroupInfo_SharedMediaNone();
	NSArray *specs = @[
		@{@"title": TGStr_Premium_BoostSlots(), @"detail": slotText, @"mode": @(TGPremiumListBoostLevels)},
		@{@"title": TGStr_Premium_WhatBoostsUnlock(), @"detail": @"", @"mode": @(TGPremiumListBoostLevels)},
		@{@"title": TGStr_Premium_GiveawaysIEntered(), @"detail": @"", @"mode": @(TGPremiumListGiveaways)},
	];
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:specs.count];
	for (NSDictionary *spec in specs) {
		TGPremiumRow *row = [[TGPremiumRow alloc] init];
		row.title = spec[@"title"];
		row.detail = spec[@"detail"];
		row.isDisclosure = YES;
		row.payload = spec[@"mode"];
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)giftCodeModels {
	TGPremiumRow *row = [[TGPremiumRow alloc] init];
	row.title = TGStr_Premium_GiftCodes();
	row.detail = @"";
	row.isDisclosure = YES;
	row.payload = @(TGPremiumListGiftCodes);
	return @[row];
}

- (NSString *)accountFooter {
	NSString *terms = self.premiumState.state.text;
	return terms.length ? terms : nil;
}

- (NSString *)featuresFooter {
	return self.features.count ? TGStr_Premium_DimmedRowsAreFeaturesThisClientCannotShow() : nil;
}

- (NSString *)boostsFooter {
	return (self.slotsLoaded && !self.slots.count) ? TGStr_Premium_BoostSlotsComeWithAPremiumSubscription() : nil;
}

#pragma mark - actions

- (void)openFeature:(TDPremiumFeature *)feature {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService viewPremiumFeatureWithFeature:feature completion:^(__unused TDOk *ok, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || error == nil)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
					   seconds:2
					  onCommit:nil];
	}];
	NSString *tag = TGPremiumFeatureTag(feature);
	NSString *subtitle = TGPremiumFeatureSubtitle(tag);
	if (!subtitle.length)
		return;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGPremiumFeatureTitle(tag)
						 message:subtitle
			   cancelButtonTitle:TGStr_Common_OK()
				   okButtonTitle:nil
				 completionBlock:nil];
	[alert show];
}

- (void)selectAccountRowsModel:(TGPremiumRow *)model {
}

- (void)selectLimitRowsModel:(TGPremiumRow *)model {
	[self showLimitDetail:model.payload];
}

- (void)selectFeatureRowsModel:(TGPremiumRow *)model {
	if ([model.action isEqualToString:@"business"]) {
		[self pushListWithMode:TGPremiumListBusiness title:TGStr_Premium_Business()];
		return;
	}
	[self openFeature:model.payload];
}

- (void)selectBoostRowsModel:(TGPremiumRow *)model {
	NSInteger mode = [model.payload integerValue];
	NSString *title = mode == TGPremiumListGiveaways ? TGStr_Premium_Giveaways() : TGStr_Premium_BoostLevels();
	[self pushListWithMode:mode title:title];
}

- (void)selectGiftCodeRowsModel:(TGPremiumRow *)model {
	[self pushListWithMode:TGPremiumListGiftCodes title:TGStr_Premium_GiftCodes()];
}

- (void)pushListWithMode:(NSInteger)mode title:(NSString *)title {
	TGPremiumListViewController *list = [[TGPremiumListViewController alloc]
		initWithMode:mode
			  chatId:0
			   title:title];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)showLimitDetail:(TDPremiumLimit *)limit {
	NSString *type = TGPremiumLimitTag(limit);
	NSString *title = TGPremiumLimitTitle(type);
	if (!title.length)
		title = type;
	if (!type.length)
		return;
	BOOL premium = [TGSettingsService isPremiumAccount];
	[TGPremiumService premiumLimitWithLimitType:limit.type completion:^(TDPremiumLimit *fresh, TDError *error) {
		TDPremiumLimit *shown = error == nil ? fresh : limit;
		NSString *message = TGStr_Premium_WithoutPremiumWithPremiumThisAccount((int)shown.defaultValue, (int)shown.premiumValue, (int)(premium ? shown.premiumValue : shown.defaultValue));
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:title
							 message:message
				   cancelButtonTitle:TGStr_Common_OK()
					   okButtonTitle:nil
					 completionBlock:nil];
		[alert show];
	}];
}

- (void)checkCode:(NSString *)code {
	__weak typeof(self) weakSelf = self;
	TGPremiumPresentGiftCode(code, ^{
		[weakSelf reloadTapped];
	});
}

@end
