#import "TGPremiumViewController.h"
#import "TGPremiumScreen.h"
#import "TGPremiumViewControllerInternal.h"
#import "TDError.h"
#import "TGSnackbar.h"
#import "TGPremiumListViewController.h"
#import "TGDateUtils.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGIcons.h"
#import "TGHexColour.h"
#import "TGClient+Files.h"
#import "TGClient+Premium.h"
#import "TGClient+Network.h"
#import "TGAlertView.h"

static const CGFloat kPremiumHeaderHeight = 86.0f;

NSString *TGPremiumDateText(id value) {
	if (![value isKindOfClass:[NSNumber class]] || [value doubleValue] <= 0)
		return @"";
	return [TGDateUtils stringForFullDate:(int)[value doubleValue]];
}

@interface TGPremiumViewController () <TGPremiumScreenSource>
@property (nonatomic, strong) NSDictionary *subscription;
@property (nonatomic, strong) NSDictionary *options;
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
	__block __weak TGPremiumViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPremiumScreenBuild(source); } style:TGPremiumScreenStyle()];
	if (!self)
		return nil;
	source = self;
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

	BOOL active = [[TGClient shared] isPremiumAccount];
	NSString *line = nil;

	if (self.subscription) {
		active = [self.subscription[@"active"] boolValue];
		NSString *expires = self.subscription[@"expiresText"];
		if ([expires isKindOfClass:[NSString class]] && expires.length)
			line = expires;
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

	[[TGClient shared] premiumSubscriptionWithCompletion:^(NSDictionary *info, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.subscription = info;
		weakSelf.subscriptionLoaded = YES;
		[weakSelf refreshHeader];
		[weakSelf refreshScreen];
	}];

	[[TGClient shared] premiumOptionsWithCompletion:^(NSDictionary *options, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.options = options;
		weakSelf.optionsLoaded = YES;
		[weakSelf refreshScreen];
	}];

	[[TGClient shared] premiumLimitsWithCompletion:^(NSArray *limits, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.limits = limits ? limits : @[];
		[weakSelf refreshScreen];
	}];

	[[TGClient shared] premiumFeaturesWithCompletion:^(NSArray *features, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.features = features ? features : @[];
		[weakSelf refreshScreen];
	}];

	if (!self.stickerShown)
		[self loadHeaderSticker];

	[self loadTranscriptionTrial];

	[[TGClient shared] availableBoostSlotsWithCompletion:^(NSArray *slots, TDError *error) {
		if (error != nil)
			[weakSelf showLoadFailure:error];
		weakSelf.slots = slots ? slots : @[];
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
	[[TGClient shared] premiumInfoStickerForMonths:0 completion:^(NSDictionary *sticker, TDError *error) {
		if (error != nil)
			return;
		long long fileId = [sticker[@"thumbnailFileId"] longLongValue];
		if (fileId <= 0)
			fileId = [sticker[@"fileId"] longLongValue];
		if (fileId <= 0)
			return;
		[[TGClient shared] downloadFile:fileId completion:^(NSString *path) {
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
	self.trialObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGSpeechRecognitionTrialDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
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
	if ([[TGClient shared] isPremiumAccount] || [self.options[@"isPremium"] boolValue])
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

- (BOOL)featureIsSupported:(NSDictionary *)feature {
	id supported = feature[@"supported"];
	return ![supported isKindOfClass:[NSNumber class]] || [supported boolValue];
}

- (NSArray *)accountRows {
	if (!self.optionsLoaded)
		return [self loadingRows];
	NSString *state = [self.options[@"isPremium"] boolValue]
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
												detail:[self formattedSize:[self.options[@"maxUploadFileSize"] longLongValue]]
											  copyable:NO]];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"account.stars"
												 title:TGStr_PeerInfo_BotBalance_Stars()
												detail:[self formattedNumber:self.options[@"starCount"]]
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
	[self.limits enumerateObjectsUsingBlock:^(id rawLimit, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"limit.%lu", (unsigned long)index];
		if (![rawLimit isKindOfClass:[NSDictionary class]]) {
			[rows addObject:[TGTableRow valueRowWithIdentifier:identifier title:@"-" detail:@"" copyable:NO]];
			return;
		}
		NSDictionary *limit = rawLimit;
		NSString *title = limit[@"title"];
		NSString *name = [title isKindOfClass:[NSString class]] && title.length ? title : limit[@"type"];
		NSString *comparison = [NSString stringWithFormat:@"%@ → %@",
			[weakSelf formattedNumber:limit[@"default"]],
			[weakSelf formattedNumber:limit[@"premium"]]];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
													   title:name ?: @""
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
	[self.features enumerateObjectsUsingBlock:^(id rawFeature, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"feature.%lu", (unsigned long)index];
		if (![rawFeature isKindOfClass:[NSDictionary class]]) {
			[rows addObject:[TGTableRow valueRowWithIdentifier:identifier title:@"-" detail:@"" copyable:NO]];
			return;
		}
		NSDictionary *feature = rawFeature;
		NSString *title = feature[@"title"];
		NSString *name = [title isKindOfClass:[NSString class]] && title.length ? title : feature[@"type"];
		if (![weakSelf featureIsSupported:feature]) {
			TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
															  title:name ?: @""
														   subtitle:TGStr_Premium_NotAvailableInThisClient()
															 action:nil];
			row.disabled = YES;
			[rows addObject:row];
			return;
		}
		NSString *subtitle = feature[@"subtitle"];
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier
														title:name ?: @""
													 subtitle:[subtitle isKindOfClass:[NSString class]] ? subtitle : @""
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
	for (NSDictionary *slot in self.slots) {
		if ([slot isKindOfClass:[NSDictionary class]] && [slot[@"free"] boolValue])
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
	NSString *terms = self.subscription[@"text"];
	return [terms isKindOfClass:[NSString class]] && terms.length ? terms : nil;
}

- (NSString *)featuresFooter {
	return self.features.count ? TGStr_Premium_DimmedRowsAreFeaturesThisClientCannotShow() : nil;
}

- (NSString *)boostsFooter {
	return (self.slotsLoaded && !self.slots.count) ? TGStr_Premium_BoostSlotsComeWithAPremiumSubscription() : nil;
}

#pragma mark - actions

- (void)openFeature:(NSDictionary *)feature {
	NSString *type = feature[@"type"];
	if ([type isKindOfClass:[NSString class]] && type.length)
		[[TGClient shared] viewPremiumFeature:type];
	NSString *subtitle = feature[@"subtitle"];
	if (![subtitle isKindOfClass:[NSString class]] || !subtitle.length)
		return;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:feature[@"title"]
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

- (void)showLimitDetail:(NSDictionary *)limit {
	NSString *type = [limit[@"type"] isKindOfClass:[NSString class]] ? limit[@"type"] : @"";
	NSString *title = [limit[@"title"] isKindOfClass:[NSString class]] && [limit[@"title"] length] ? limit[@"title"] : type;
	if (!type.length)
		return;
	BOOL premium = [[TGClient shared] isPremiumAccount];
	[[TGClient shared] premiumLimit:type completion:^(NSDictionary *fresh, TDError *error) {
		NSDictionary *shown = error == nil ? fresh : limit;
		NSString *message = TGStr_Premium_WithoutPremiumWithPremiumThisAccount((int)[shown[@"default"] integerValue], (int)[shown[@"premium"] integerValue], (int)[shown[premium ? @"premium" : @"default"] integerValue]);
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
	[[TGClient shared] checkGiftCode:code completion:^(NSDictionary *info, TDError *error) {
		if (error != nil) {
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_GiftLink_Title()
								 message:TGStr_Login_InvalidCodeError()
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
			[alert show];
			return;
		}
		NSMutableString *message = [NSMutableString string];
		NSInteger months = [info[@"months"] integerValue];
		NSInteger days = [info[@"days"] integerValue];
		if (months > 0)
			[message appendFormat:@"%@\n", TGStr_Premium_MonthsOfPremium(months)];
		else if (days > 0)
			[message appendFormat:@"%@\n", TGStr_Premium_DaysOfPremium(days)];
		if ([info[@"fromGiveaway"] boolValue])
			[message appendFormat:@"%@\n", TGStr_Premium_FromAGiveaway()];
		NSString *created = TGPremiumDateText(info[@"creationDate"]);
		if (created.length)
			[message appendFormat:@"%@\n", TGStr_Premium_CreatedDate(created)];

		if ([info[@"used"] boolValue]) {
			NSString *usedDate = TGPremiumDateText(info[@"useDate"]);
			[message appendString:usedDate.length
				? TGStr_GiftLink_UsedFooter(usedDate)
				: TGStr_Premium_AlreadyUsed()];
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_GiftLink_Title()
								 message:message
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
			[alert show];
			return;
		}

		[message appendString:TGStr_GiftLink_NotUsedFooter()];
		void (^applied)(TDError *) = ^(TDError *error) {
			NSString *failure = TGFriendlyErrorText(error.message, TGStr_Premium_TheCodeCouldNotBeRedeemed());
			NSString *resultTitle = TGStr_GiftLink_Title();
			NSString *resultText = error == nil ? TGStr_Premium_TheCodeWasAppliedToThis() : failure;
			TGAlertView *result = [TGAlertView alloc];
			result = [result initWithTitle:resultTitle
								   message:resultText
						 cancelButtonTitle:TGStr_Common_OK()
							 okButtonTitle:nil
						   completionBlock:nil];
			[result show];
			if (error == nil)
				[weakSelf reloadTapped];
		};
		void (^redeem)(bool) = ^(bool okPressed) {
			if (!okPressed)
				return;
			[[TGClient shared] applyGiftCode:code completion:applied];
		};
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_GiftLink_Title()
							 message:message
				   cancelButtonTitle:TGStr_Common_Close()
					   okButtonTitle:TGStr_GiftLink_UseLink()
					 completionBlock:redeem];
		[alert show];
	}];
}

@end
