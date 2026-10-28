#import "TGEmojiStatusPickerViewController.h"
#import "TGFlattenAccount.h"
#import "TDUser.h"
#import "TDError.h"
#import "TGEmojiStatusPickerScreen.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Account.h"
#import "TGClient+UserStatus.h"
#import "TGImageDecode.h"
#import "TGPopupMenu.h"

static const CGFloat kThumbSide = 28.0f;

static void TGEmojiStatusComplain(NSString *message) {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

static NSNumber *TGEmojiStatusThumbFileId(NSDictionary *icon) {
	NSNumber *thumb = [icon[@"thumbFileId"] isKindOfClass:[NSNumber class]]
		? icon[@"thumbFileId"]
		: nil;
	if (!thumb)
		thumb = [icon[@"stickerFileId"] isKindOfClass:[NSNumber class]]
			? icon[@"stickerFileId"]
			: nil;
	return thumb;
}

@interface TGEmojiStatusPickerViewController () <TGEmojiStatusPickerScreenSource>
@property (nonatomic, strong) NSArray *icons;
@property (nonatomic, assign) int64_t currentCustomEmojiId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSMutableDictionary *thumbnails;
@property (nonatomic, strong) NSMutableSet *thumbnailsRequested;
@property (nonatomic, assign) BOOL thumbnailRefreshPending;
@property (nonatomic, assign) CGPoint menuPoint;
@property (nonatomic, strong) id userProfileObserverToken;
@property (nonatomic, assign) BOOL applyingStatus;
@end

@implementation TGEmojiStatusPickerViewController

- (instancetype)init {
	__block __weak TGEmojiStatusPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGEmojiStatusPickerScreenBuild(source); } style:TGEmojiStatusPickerScreenStyle()];
	if (!self)
		return nil;
	source = self;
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
	self.userProfileObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGUserProfileDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					TGEmojiStatusPickerViewController *strongSelf = weakSelf;
					if (!strongSelf || strongSelf.chatId)
						return;
					int64_t myUserId = [[TGClient shared].me[@"id"] longLongValue];
					if (!myUserId || [note.userInfo[@"userId"] longLongValue] != myUserId)
						return;
					[strongSelf reload];
				}];
}

- (void)dealloc {
	if (_userProfileObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userProfileObserverToken];
}

- (void)applyCurrent:(NSDictionary *)current {
	self.currentCustomEmojiId = [current[@"customEmojiId"] longLongValue];
	__weak typeof(self) weakSelf = self;
	void (^onIcons)(NSArray *) = ^(NSArray *icons) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.icons = [icons isKindOfClass:[NSArray class]] ? icons : @[];
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	};
	if (self.chatId)
		[[TGClient shared] pickableChatEmojiStatusIconsForChat:self.chatId completion:onIcons];
	else
		[[TGClient shared] pickableEmojiStatusIconsWithCompletion:onIcons];
}

- (void)reload {
	if (self.chatId) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] emojiStatusForChat:self.chatId completion:^(NSDictionary *current) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf applyCurrent:current];
		}];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] accountInfoWithCompletion:^(TDUser *user, TDError *error) {
		NSDictionary *account = TGAccountUserRow(user);
		int64_t myUserId = [account[@"id"] longLongValue];
		[[TGClient shared] emojiStatusForUser:myUserId completion:^(NSDictionary *current) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf applyCurrent:current];
		}];
	}];
}

- (void)fetchThumbnailForIcon:(NSDictionary *)icon {
	long long fileId = [TGEmojiStatusThumbFileId(icon) longLongValue];
	if (fileId <= 0)
		return;
	NSNumber *key = @(fileId);
	if (self.thumbnails[key] || [self.thumbnailsRequested containsObject:key])
		return;
	[self.thumbnailsRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] downloadFile:fileId completion:^(NSString *path) {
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
	[self.icons enumerateObjectsUsingBlock:^(NSDictionary *icon, NSUInteger index, BOOL *stop) {
		NSNumber *thumb = TGEmojiStatusThumbFileId(icon);
		UIImage *thumbImage = thumb ? self.thumbnails[@([thumb integerValue])] : nil;
		NSString *glyph = [icon[@"emoji"] isKindOfClass:[NSString class]] ? icon[@"emoji"] : @"";
		if (!thumbImage)
			[self fetchThumbnailForIcon:icon];
		NSString *title = thumbImage ? @"" : (glyph.length ? glyph : @"?");
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"icon.%lu", (unsigned long)index]
													   title:title
													subtitle:nil
													   image:thumbImage
													  action:nil];
		row = [row styledWithTitleStyle:TGTableTextStyleRegular28 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		int64_t emojiId = [icon[@"customEmojiId"] longLongValue];
		[rows addObject:[[row tappedWith:^{ [weakSelf tapIconAtIndex:index]; }]
			checkedWhen:emojiId != 0 && emojiId == self.currentCustomEmojiId]];
	}];
	return rows;
}

- (void)tapNoStatus {
	if (!self.loaded || self.applyingStatus)
		return;
	[self applyEmojiId:0 expirationDate:0];
}

- (void)tapIconAtIndex:(NSUInteger)index {
	if (!self.loaded || self.applyingStatus)
		return;
	NSDictionary *icon = index < self.icons.count ? self.icons[index] : nil;
	int64_t emojiId = [icon[@"customEmojiId"] longLongValue];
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
	int64_t previous = self.currentCustomEmojiId;
	self.currentCustomEmojiId = emojiId;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	void (^done)(BOOL, NSString *) = ^(BOOL ok, NSString *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.applyingStatus = NO;
		if (ok)
			return;
		strongSelf.currentCustomEmojiId = previous;
		[strongSelf refreshScreen];
		NSString *fallback = strongSelf.chatId
			? TGStr_EmojiStatusPicker_ChatRejectedBoost()
			: TGStr_EmojiStatusPicker_MyRejectedPremium();
		TGEmojiStatusComplain(TGFriendlyErrorText(error, fallback));
	};
	TGClient *client = [TGClient shared];
	if (self.chatId)
		[client setChatEmojiStatusCustomEmojiId:emojiId
								 expirationDate:expirationDate
										forChat:self.chatId
									 completion:done];
	else
		[client setMyEmojiStatusCustomEmojiId:emojiId expirationDate:expirationDate completion:done];
}

@end
