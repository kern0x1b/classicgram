#import "TGEmojiStatusPickerViewController.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGEmojiStatusPickerListBridge.h"
#import "TGEmojiStatusPickerModels.h"
#import "TGEmojiStatusPickerFields.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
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
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGSettingsService.h"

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

@interface TGEmojiStatusPickerViewController () <TGEmojiStatusPickerListHandler>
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
@property (nonatomic, strong) TGEmojiStatusPickerListBridge *list;
@end

@implementation TGEmojiStatusPickerViewController

- (instancetype)init {
	TGEmojiStatusPickerListBridge *list = [[TGEmojiStatusPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_icons = [NSArray array];
		_thumbnails = [NSMutableDictionary dictionary];
		_thumbnailsRequested = [NSMutableSet set];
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
	self.userProfileObserverToken = [TGUserProfileDidChange observeOnMainQueue:^(TGUserProfileDidChangePayload *payload) {
		TGEmojiStatusPickerViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId)
			return;
		int64_t myUserId = [[TGSettingsService me][@"id"] longLongValue];
		if (!myUserId || payload.userId != myUserId)
			return;
		[strongSelf reload];
	}];
}

- (void)dealloc {
	if (_userProfileObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userProfileObserverToken];
}

- (void)loadModelsWithCompletion:(void (^)(TGEmojiStatusPickerModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	void (^fail)(NSString *, NSInteger) = ^(NSString *message, NSInteger code) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf) {
			strongSelf.loadError = message;
			strongSelf.loaded = YES;
		}
		completion(nil, [NSError errorWithDomain:@"TGEmojiStatusPicker" code:code userInfo:nil]);
	};
	void (^onIcons)(NSArray *, TDError *) = ^(NSArray *stickers, TDError *iconsError) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			completion(nil, [NSError errorWithDomain:@"TGEmojiStatusPicker" code:1 userInfo:nil]);
			return;
		}
		if (iconsError) {
			fail(TGFriendlyErrorText(iconsError.message, TGStr_Login_UnknownError()), iconsError.code);
			return;
		}
		strongSelf.loadError = nil;
		strongSelf.icons = stickers;
		strongSelf.loaded = YES;
		TGEmojiStatusPickerModels *container = [[TGEmojiStatusPickerModels alloc] init];
		container.models = [strongSelf iconModels];
		completion(container, nil);
	};
	void (^afterStatus)(TDEmojiStatus *, TDError *) = ^(TDEmojiStatus *current, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			fail(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()), error.code);
			return;
		}
		strongSelf.currentCustomEmojiId = TGEmojiStatusCustomEmojiId(current);
		if (strongSelf.chatId)
			[TGPremiumService pickableChatEmojiStatusStickersForChat:strongSelf.chatId completion:onIcons];
		else
			[TGPremiumService pickableEmojiStatusStickersWithCompletion:onIcons];
	};
	if (self.chatId) {
		[TGContactsService emojiStatusForChat:self.chatId completion:^(TDEmojiStatus *current, TDSticker *sticker, TDError *error) {
			afterStatus(current, error);
		}];
		return;
	}
	[TGAccountInfoService currentUserWithCompletion:^(TDUser *user, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			completion(nil, [NSError errorWithDomain:@"TGEmojiStatusPicker" code:1 userInfo:nil]);
			return;
		}
		if (error) {
			fail(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()), error.code);
			return;
		}
		[TGContactsService emojiStatusForUser:user.identifier completion:^(TDEmojiStatus *current, TDSticker *sticker, TDError *statusError) {
			afterStatus(current, statusError);
		}];
	}];
}

- (NSArray *)iconModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.icons.count];
	for (TDSticker *icon in self.icons) {
		int64_t thumb = TGStickerPreviewFileId(icon);
		UIImage *thumbImage = thumb ? self.thumbnails[@(thumb)] : nil;
		if (!thumbImage)
			[self fetchThumbnailForSticker:icon];
		NSString *glyph = icon.emoji;
		NSString *title = thumbImage ? @"" : (glyph.length ? glyph : @"?");
		[models addObject:@{
			@"title": title,
			@"image": thumbImage ?: [NSNull null],
			@"emojiId": @(TGStickerCustomEmojiId(icon)),
		}];
	}
	return models;
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.bridge loadWithCompletion:^(__unused NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf refreshScreen];
	}];
}

- (void)fetchThumbnailForSticker:(TDSticker *)sticker {
	int64_t fileId = TGStickerPreviewFileId(sticker);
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
		strongSelf.list.models = [strongSelf iconModels];
		[strongSelf refreshScreen];
	});
}

- (NSString *)footerText {
	if (self.loadError)
		return self.loadError;
	return self.chatId ? TGStr_EmojiStatusPicker_ChatFooterBoost() : TGStr_EmojiStatusPicker_MyFooterPremium();
}

- (BOOL)noneSelected {
	return self.currentCustomEmojiId == 0;
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	int64_t emojiId = [model[@"emojiId"] longLongValue];
	return emojiId != 0 && emojiId == self.currentCustomEmojiId;
}

- (void)selectModel:(NSDictionary *)model {
	NSUInteger index = [self.list.models indexOfObject:model];
	if (index == NSNotFound)
		return;
	[self tapIconAtIndex:index];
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
	TDSticker *icon = index < self.icons.count ? self.icons[index] : nil;
	int64_t emojiId = TGStickerCustomEmojiId(icon);
	if (!emojiId)
		return;

	NSInteger sectionIndex = NSNotFound;
	NSArray *sections = self.screen.sections;
	for (NSInteger candidate = 0; candidate < (NSInteger)sections.count; candidate++) {
		if ([((TGTableSection *)sections[(NSUInteger)candidate]).identifier isEqualToString:@"icons"]) {
			sectionIndex = candidate;
			break;
		}
	}
	if (sectionIndex == NSNotFound)
		return;
	NSIndexPath *path = [NSIndexPath indexPathForRow:(NSInteger)index inSection:sectionIndex];
	CGRect rect = [self.tableView rectForRowAtIndexPath:path];
	self.menuPoint = [self.tableView convertPoint:CGPointMake(CGRectGetWidth(rect) / 2, CGRectGetMaxY(rect) - 10)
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
	void (^done)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.applyingStatus = NO;
		if (error == nil) {
			strongSelf.currentCustomEmojiId = emojiId;
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf refreshScreen];
		NSString *rejected = strongSelf.chatId
			? TGStr_EmojiStatusPicker_ChatRejectedBoost()
			: TGStr_EmojiStatusPicker_MyRejectedPremium();
		TGEmojiStatusComplain(TGFriendlyErrorText(error.message, rejected));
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
