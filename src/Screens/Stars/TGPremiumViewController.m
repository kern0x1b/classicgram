#import "TGPremiumViewController.h"
#import "TGNotificationCatalog.h"
#import "TGPremiumScreen.h"
#import "TGPremiumViewControllerInternal.h"
#import "TDError.h"
#import "TGSnackbar.h"
#import "TGPremiumGiftCode.h"
#import "TGPremiumListViewController.h"
#import "TGDateUtils.h"
#import "TGTableRow.h"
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

@interface TGPremiumViewController () <TGPremiumScreenSource>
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
@end

@implementation TGPremiumViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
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

- (NSArray *)loadingRows {
	return @[ [TGTableRow valueRowWithIdentifier:@"loading"
										   title:TGStr_Channel_NotificationLoading()
										  detail:@""
										copyable:NO] ];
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

- (NSArray *)accountRows {
	if (!self.optionsLoaded)
		return [self loadingRows];
	NSString *state = [TGSettingsService isPremiumAccount]
		? TGStr_Stars_Subscription_Active()
		: TGStr_PrivacySettings_PasscodeOff();
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.premium"
												 title:TGStr_Premium_Premium()
												detail:state
											  copyable:NO]];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.speed"
												 title:TGStr_Premium_FasterSpeed()
												detail:state
											  copyable:NO]];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.upload"
												 title:TGStr_Premium_UploadSize()
												detail:self.uploadLimit ? [self formattedSize:self.uploadLimit.value] : @"-"
											  copyable:NO]];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.stars"
												 title:TGStr_PeerInfo_BotBalance_Stars()
												detail:[self formattedNumber:self.starCount ? @(self.starCount.value) : nil]
											  copyable:NO]];
	if ([self showsTranscriptionRow])
		[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.transcription"
													 title:TGStr_Premium_VoiceToText()
													detail:[self transcriptionTrialText]
												  copyable:NO]];
	return rows;
}

- (NSArray *)limitRows {
	if (!self.limits.count)
		return [self loadingRows];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.limits enumerateObjectsUsingBlock:^(TDPremiumLimit *limit, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"limit.%lu", (unsigned long)index];
		NSString *tag = TGPremiumLimitTag(limit);
		NSString *title = TGPremiumLimitTitle(tag);
		NSString *name = title.length ? title : tag;
		NSString *comparison = [NSString stringWithFormat:@"%@ → %@",
			[weakSelf formattedNumber:@(limit.defaultValue)],
			[weakSelf formattedNumber:@(limit.premiumValue)]];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
													   title:name
													  detail:comparison
													copyable:NO];
		row.action = ^{ [weakSelf showLimitDetail:limit]; };
		[rows addObject:row];
	}];
	return rows;
}

- (NSArray *)featureRows {
	if (!self.features.count)
		return [self loadingRows];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.features enumerateObjectsUsingBlock:^(TDPremiumFeature *feature, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"feature.%lu", (unsigned long)index];
		NSString *tag = TGPremiumFeatureTag(feature);
		NSString *title = TGPremiumFeatureTitle(tag);
		NSString *name = title.length ? title : tag;
		if (![weakSelf featureIsSupported:feature]) {
			TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
															  title:name
														   subtitle:TGStr_Premium_NotAvailableInThisClient()
															 action:nil];
			row.disabled = YES;
			[rows addObject:row];
			return;
		}
		NSString *subtitle = TGPremiumFeatureSubtitle(tag);
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier
														title:name
													 subtitle:subtitle
													   action:^{ [weakSelf openFeature:feature]; }]];
	}];
	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"feature.business"
													  title:TGStr_Premium_Business()
													 detail:@""
													 action:^{
		[weakSelf pushListWithMode:TGPremiumListBusiness title:TGStr_Premium_Business()];
	}]];
	return rows;
}

- (NSArray *)boostRows {
	if (!self.slotsLoaded)
		return [self loadingRows];
	NSInteger free = 0;
	for (TDChatBoostSlot *slot in self.slots) {
		if (slot.currentlyBoostedChatId == 0)
			free++;
	}
	NSString *slotText = self.slots.count
		? TGStr_Premium_FreeOfTotal([@(free) stringValue], [@(self.slots.count) stringValue])
		: TGStr_GroupInfo_SharedMediaNone();
	__weak typeof(self) weakSelf = self;
	return @[
		[TGTableRow disclosureRowWithIdentifier:@"boost.slots"
										  title:TGStr_Premium_BoostSlots()
										 detail:slotText
										 action:^{ [weakSelf pushListWithMode:TGPremiumListBoostLevels title:TGStr_Premium_BoostLevels()]; }],
		[TGTableRow disclosureRowWithIdentifier:@"boost.levels"
										  title:TGStr_Premium_WhatBoostsUnlock()
										 detail:@""
										 action:^{ [weakSelf pushListWithMode:TGPremiumListBoostLevels title:TGStr_Premium_BoostLevels()]; }],
		[TGTableRow disclosureRowWithIdentifier:@"boost.giveaways"
										  title:TGStr_Premium_GiveawaysIEntered()
										 detail:@""
										 action:^{ [weakSelf pushListWithMode:TGPremiumListGiveaways title:TGStr_Premium_Giveaways()]; }],
	];
}

- (NSArray *)giftCodeRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow disclosureRowWithIdentifier:@"gift_code"
												title:TGStr_Premium_GiftCodes()
											   detail:@""
											   action:^{ [weakSelf pushListWithMode:TGPremiumListGiftCodes title:TGStr_Premium_GiftCodes()]; }] ];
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
