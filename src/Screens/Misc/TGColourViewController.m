#import "TGColourViewController.h"
#import "TGColourScreen.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSettingsService.h"
#import "TDLib.h"

static void TGColourComplain(NSString *message) {
	UIAlertView *alert =
		[[UIAlertView alloc] initWithTitle:nil
								   message:message
								  delegate:nil
						 cancelButtonTitle:TGStr_Common_OK()
						 otherButtonTitles:nil];
	[alert show];
}

static NSString *TGColourName(NSInteger colorId) {
	if (colorId < 0)
		colorId = 0;
	switch (colorId) {
		case 0: return TGStr_Misc_ColourNameRed();
		case 1: return TGStr_Misc_ColourNameOrange();
		case 2: return TGStr_Misc_ColourNameViolet();
		case 3: return TGStr_Misc_ColourNameGreen();
		case 4: return TGStr_Misc_ColourNameCyan();
		case 5: return TGStr_Misc_ColourNameBlue();
		case 6: return TGStr_Misc_ColourNamePink();
		default: return TGStr_Misc_ColourNumbered((long)(colorId + 1));
	}
}

static UIImage *TGColourSwatch(UIColor *colour) {
	CGRect rect = CGRectMake(0, 0, 28, 28);
	UIGraphicsBeginImageContextWithOptions(rect.size, NO, 0.0f);
	UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:rect];
	[colour setFill];
	[path fill];
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

static UIColor *TGColourFromRGBInteger(NSInteger rgb) {
	return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0f
						   green:((rgb >> 8) & 0xFF) / 255.0f
							blue:(rgb & 0xFF) / 255.0f
						   alpha:1.0f];
}

@interface TGColourViewController () <TGColourScreenSource>
@property (nonatomic, assign) NSInteger accentColorId;
@property (nonatomic, assign) NSInteger profileColorId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL settingBusy;
@property (nonatomic, assign) int64_t chatId;
@end

@implementation TGColourViewController

- (instancetype)init {
	__block __weak TGColourViewController *source = nil;
	self = [super initWithBuilder:^{ return TGColourScreenBuild(source); } style:TGColourScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_accentColorId = -1;
	_profileColorId = -1;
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
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(catalogChanged:)
												 name:[TGSettingsService accentColorCatalogDidChangeNotificationName]
											   object:nil];
	[self reload];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)catalogChanged:(NSNotification *)note {
	[self refreshScreen];
}

- (void)reload {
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
		[strongSelf refreshScreen];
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

- (NSArray *)accentRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSNumber *colorIdValue in [TGSettingsService pickableAccentColorIds]) {
		NSInteger colorId = [colorIdValue integerValue];
		NSInteger rgb = [[TGSettingsService rgbForAccentColorId:colorId] integerValue];
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"accent.%ld", (long)colorId]
													   title:TGColourName(colorId)
													subtitle:nil
													   image:TGColourSwatch(TGColourFromRGBInteger(rgb))
													  action:nil];
		row = [row styledWithTitleStyle:TGTableTextStyleSystem detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		[rows addObject:[[row tappedWith:^{ [weakSelf selectAccentColorId:colorId]; }]
			checkedWhen:colorId == self.accentColorId]];
	}
	return rows;
}

- (NSArray *)profileRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	TGTableRow *none = [TGTableRow valueRowWithIdentifier:@"profile.none"
													title:TGStr_Stickers_SuggestNone()
												   detail:nil
												 copyable:NO];
	[rows addObject:[[none tappedWith:^{ [weakSelf selectProfileColorId:-1]; }]
		checkedWhen:self.profileColorId < 0]];
	for (NSNumber *colorIdValue in [TGSettingsService pickableProfileAccentColorIds]) {
		NSInteger colorId = [colorIdValue integerValue];
		NSArray *gradient = [TGSettingsService profileGradientForColorId:colorId];
		NSInteger rgb = [gradient.firstObject integerValue];
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"profile.%ld", (long)colorId]
													   title:TGColourName(colorId)
													subtitle:nil
													   image:TGColourSwatch(TGColourFromRGBInteger(rgb))
													  action:nil];
		row = [row styledWithTitleStyle:TGTableTextStyleSystem detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		[rows addObject:[[row tappedWith:^{ [weakSelf selectProfileColorId:colorId]; }]
			checkedWhen:colorId == self.profileColorId]];
	}
	return rows;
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
