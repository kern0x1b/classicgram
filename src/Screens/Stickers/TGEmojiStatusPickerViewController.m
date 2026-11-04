#import "TGEmojiStatusPickerViewController.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGEmojiStatusPickerScreen.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGFileDownloadService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAccountInfoService.h"
#import "TGClient+UserStatus.h"
#import "TGContactsService.h"
#import "TGPremiumService.h"
#import "TGImageDecode.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"

static const CGFloat kThumbSide = 28.0f;

static void TGEmojiStatusComplain(NSString *message) {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

static int64_t TGEmojiStatusThumbFileId(TGEmojiBadge *icon) {
	return icon.thumbFileId ?: icon.stickerFileId;
}

@interface TGEmojiStatusPickerViewController () <TGEmojiStatusPickerScreenSource>
@property (nonatomic, strong) NSArray *icons;
@property (nonatomic, assign) int64_t currentCustomEmojiId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, copy) NSString *loadError;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSMutableDictionary *thumbnails;
@property (nonatomic, strong) NSMutableSet *thumbnailsRequested;
@property (nonatomic, assign) BOOL thumbnailRefreshPending;
@property (nonatomic, assign) CGPoint menuPoint;
@property (nonatomic, strong) id userProfileObserverToken;
@property (nonatomic, assign) BOOL applyingStatus;
@property (nonatomic, strong) TGActionSheet *clearSheet;
@end

@implementation TGEmojiStatusPickerViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	_icons = [NSArray array];
	_thumbnails = [NSMutableDictionary dictionary];
	_thumbnailsRequested = [NSMutableSet set];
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
	[self reload];

	__weak typeof(self) weakSelf = self;
	self.userProfileObserverToken = [TGUserProfileDidChange observeOnMainQueue:^(TGUserProfileDidChangePayload *payload) {
		TGEmojiStatusPickerViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId)
			return;
		int64_t myUserId = [[TGClient shared].me[@"id"] longLongValue];
		if (!myUserId || payload.userId != myUserId)
			return;
		[strongSelf reload];
	}];
}

- (void)dealloc {
	if (_userProfileObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userProfileObserverToken];
}

- (void)applyCurrent:(TGEmojiBadge *)current {
	self.currentCustomEmojiId = current.customEmojiId;
	__weak typeof(self) weakSelf = self;
	void (^onIcons)(NSArray *, TDError *) = ^(NSArray *icons, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadError = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			strongSelf.loaded = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loadError = nil;
		strongSelf.icons = icons;
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	};
	if (self.chatId)
		[TGPremiumService pickableChatEmojiStatusIconsForChat:self.chatId completion:onIcons];
	else
		[TGPremiumService pickableEmojiStatusIconsWithCompletion:onIcons];
}

- (void)reload {
	if (self.chatId) {
		__weak typeof(self) weakSelf = self;
		[TGContactsService emojiStatusForChat:self.chatId completion:^(TGEmojiBadge *current) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf applyCurrent:current];
		}];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService currentUserWithCompletion:^(TDUser *user, TDError *error) {
		int64_t myUserId = user.identifier;
		[TGContactsService emojiStatusForUser:myUserId completion:^(TGEmojiBadge *current) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf applyCurrent:current];
		}];
	}];
}

- (void)fetchThumbnailForIcon:(TGEmojiBadge *)icon {
	int64_t fileId = TGEmojiStatusThumbFileId(icon);
	if (fileId <= 0)
		return;
	NSNumber *key = @(fileId);
	if (self.thumbnails[key] || [self.thumbnailsRequested containsObject:key])
		return;
	[self.thumbnailsRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *image = TGDecodeSquareThumbnail(path, kThumbSide);
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				__strong typeof(weakSelf) strongSelf = weakSelf;
				if (!strongSelf)
					return;
				strongSelf.thumbnails[key] = image;
				[strongSelf thumbnailLoaded];
			});
		});
	}];
}

- (void)thumbnailLoaded {
	if (self.thumbnailRefreshPending)
		return;
	self.thumbnailRefreshPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.thumbnailRefreshPending = NO;
		[strongSelf refreshScreen];
	});
}

- (NSString *)footerText {
	if (self.loadError)
		return self.loadError;
	return self.chatId ? TGStr_EmojiStatusPicker_ChatFooterBoost() : TGStr_EmojiStatusPicker_MyFooterPremium();
}

- (NSArray *)noneRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:@"status.none"
													   title:TGStr_EmojiStatusPicker_NoStatus()
													subtitle:nil
													  action:nil]
		styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
	return @[ [[row tappedWith:^{ [weakSelf tapNoStatus]; }] checkedWhen:self.currentCustomEmojiId == 0] ];
}

- (NSArray *)iconRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.icons enumerateObjectsUsingBlock:^(TGEmojiBadge *icon, NSUInteger index, BOOL *stop) {
		int64_t thumb = TGEmojiStatusThumbFileId(icon);
		UIImage *thumbImage = thumb ? self.thumbnails[@(thumb)] : nil;
		NSString *glyph = icon.emoji ?: @"";
		if (!thumbImage)
			[self fetchThumbnailForIcon:icon];
		NSString *title = thumbImage ? @"" : (glyph.length ? glyph : @"?");
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"icon.%lu", (unsigned long)index]
													   title:title
													subtitle:nil
													   image:thumbImage
													  action:nil];
		row = [row styledWithTitleStyle:TGTableTextStyleRegular28 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		int64_t emojiId = icon.customEmojiId;
		[rows addObject:[[row tappedWith:^{ [weakSelf tapIconAtIndex:index]; }]
			checkedWhen:emojiId != 0 && emojiId == self.currentCustomEmojiId]];
	}];
	return rows;
}

- (NSArray *)clearRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow destructiveRowWithIdentifier:@"recent.clear"
												  title:TGStr_EmojiStatusPicker_ClearRecent()
												enabled:YES
												 action:^{ [weakSelf confirmClearRecent]; }] ];
}

- (void)confirmClearRecent {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_EmojiStatusPicker_ClearRecent() action:@"clear"
											  type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel]
	];
	__weak typeof(self) weakSelf = self;
	self.clearSheet = [[TGActionSheet alloc] initWithTitle:nil
												   actions:actions
												actionBlock:^(__unused id target, NSString *action) {
		TGEmojiStatusPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.clearSheet = nil;
		if ([action isEqualToString:@"clear"])
			[strongSelf clearRecentStatuses];
	}
												   target:self];
	UIView *host = self.navigationController.view ?: self.view;
	[self.clearSheet tg_showFromRect:CGRectMake(CGRectGetMidX(host.bounds), CGRectGetMidY(host.bounds), 1, 1)
							  inView:host];
}

- (void)clearRecentStatuses {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService clearRecentEmojiStatusesWithCompletion:^(TDOk *result, TDError *error) {
		TGEmojiStatusPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGEmojiStatusComplain(TGFriendlyErrorText(error.message, TGStr_EmojiStatusPicker_ClearRecentFailed()));
			return;
		}
		[strongSelf reload];
	}];
}

- (void)tapNoStatus {
	if (!self.loaded || self.applyingStatus)
		return;
	[self applyEmojiId:0 expirationDate:0];
}

- (void)tapIconAtIndex:(NSUInteger)index {
	if (!self.loaded || self.applyingStatus)
		return;
	TGEmojiBadge *icon = index < self.icons.count ? self.icons[index] : nil;
	int64_t emojiId = icon.customEmojiId;
	if (!emojiId)
		return;

	UITableView *table = self.tableView;
	CGRect rect = [table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:1]];
	self.menuPoint = [table convertPoint:CGPointMake(CGRectGetWidth(rect) / 2, CGRectGetMaxY(rect) - 10)
								  toView:self.navigationController.view];
	[self askExpirationForEmojiId:emojiId];
}

- (void)askExpirationForEmojiId:(int64_t)emojiId {
	NSArray *items = @[
		@{@"title" : TGStr_MessageTimer_Forever()},
		@{@"title" : TGStr_MessageTimer_Hours(1)},
		@{@"title" : TGStr_MessageTimer_Hours(2)},
		@{@"title" : TGStr_MessageTimer_Hours(8)},
		@{@"title" : TGStr_MessageTimer_Days(2)},
	];
	NSArray *seconds = @[ @0, @(3600), @(2 * 3600), @(8 * 3600), @(2 * 24 * 3600) ];

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:self.menuPoint inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGEmojiStatusPickerViewController *strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
						  return;
					  NSInteger duration = [seconds[choice] integerValue];
					  int32_t expirationDate = duration > 0
						  ? (int32_t)([[NSDate date] timeIntervalSince1970] + duration)
						  : 0;
					  [strongSelf applyEmojiId:emojiId expirationDate:expirationDate];
				  }];
}

- (void)applyEmojiId:(int64_t)emojiId expirationDate:(int32_t)expirationDate {
	if (self.applyingStatus)
		return;
	self.applyingStatus = YES;

	__weak typeof(self) weakSelf = self;
	void (^done)(BOOL, NSString *) = ^(BOOL ok, NSString *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.applyingStatus = NO;
		if (ok) {
			strongSelf.currentCustomEmojiId = emojiId;
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf refreshScreen];
		NSString *fallback = strongSelf.chatId
			? TGStr_EmojiStatusPicker_ChatRejectedBoost()
			: TGStr_EmojiStatusPicker_MyRejectedPremium();
		TGEmojiStatusComplain(TGFriendlyErrorText(error, fallback));
	};
	if (self.chatId)
		[TGPremiumService setChatEmojiStatusCustomEmojiId:emojiId
		                                                  expirationDate:expirationDate
		                                                  forChat:self.chatId
		                                                  completion:done];
	else
		[TGPremiumService setMyEmojiStatusCustomEmojiId:emojiId expirationDate:expirationDate completion:done];
}

@end
