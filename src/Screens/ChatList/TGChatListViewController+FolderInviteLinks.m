#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummaryKey.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGChatDateKind.h"
#import "TGClient+ChatManagement.h"
#import "TGChatListViewControllerInternal.h"
#import "TGAvatarArrivalCoalescer.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGChatViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGFlattenChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatDerivation.h"
#import "TGFolderListViewController.h"
#import "TGStoryComposer.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsViewController.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"

static NSString *TGAvatarKeyForPoster(NSDictionary *poster);

typedef NS_ENUM(NSInteger, TGFirstAvatarLookupResult) {
	TGFirstAvatarLookupNone,
	TGFirstAvatarLookupPending,
	TGFirstAvatarLookupReady,
};

@interface TGFirstAvatarStore : NSObject

@property (nonatomic, strong, readonly) NSMutableDictionary *images;
@property (nonatomic, strong, readonly) NSMutableSet *pending;
@property (nonatomic, strong, readonly) NSMutableArray *waiters;
@property (nonatomic, assign) BOOL finished;

+ (instancetype)shared;

@end

@implementation TGFirstAvatarStore

+ (instancetype)shared {
	static TGFirstAvatarStore *store = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		store = [[TGFirstAvatarStore alloc] init];
	});
	return store;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_images = [NSMutableDictionary dictionary];
		_pending = [NSMutableSet set];
		_waiters = [NSMutableArray array];
	}
	return self;
}

@end

@implementation TGChatListViewController (FolderInviteLinks)

#pragma mark - folder invite links

- (void)askFolderInviteLink {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_ChatList_AddFolder()
						 message:TGStr_ChatListFolder_PasteLink()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_ChatListFolder_Check(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	UITextField *field = [alert textFieldAtIndex:0];
	field.keyboardType = UIKeyboardTypeURL;
	field.autocapitalizationType = UITextAutocapitalizationTypeNone;
	field.autocorrectionType = UITextAutocorrectionTypeNo;
	alert.tag = 21;
	[alert show];
}

- (void)checkFolderInviteLink:(NSString *)link {
	[TGChatFolderLinkPreviewViewController presentForInviteLink:link
									   fromNavigationController:self.navigationController];
}

- (UIView *)folderStripWithWidth:(CGFloat)width top:(CGFloat)top {
	UIView *strip = [[UIView alloc] initWithFrame:CGRectMake(0, top, width, kFolderStripHeight)];
	strip.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIImage *background = TGScopeBarBackgroundImage();
	if (background) {
		UIImageView *plate = [[UIImageView alloc] initWithImage:background];
		plate.frame = strip.bounds;
		plate.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[strip addSubview:plate];
	} else {
		strip.backgroundColor = [[TGTheme shared] listBackgroundColour];
	}

	UIScrollView *scroller = [[UIScrollView alloc] initWithFrame:strip.bounds];
	scroller.backgroundColor = [UIColor clearColor];
	scroller.showsHorizontalScrollIndicator = NO;
	scroller.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[strip addSubview:scroller];

	UIImage *normalPlate = [[UIImage imageNamed:@"SearchBarScopeButton.png"]
		stretchableImageWithLeftCapWidth:6
							topCapHeight:11];
	UIImage *selectedPlate = [[UIImage imageNamed:@"SearchBarScopeButton_Highlighted.png"]
		stretchableImageWithLeftCapWidth:6
							topCapHeight:11];

	NSArray *entries = [self folderStripEntries];

	UIFont *font = [UIFont boldSystemFontOfSize:12];
	CGFloat x = kFolderChipGap;
	for (NSInteger i = 0; i < entries.count; i++) {
		UIButton *button = [self folderStripButtonForEntry:entries[i] font:font left:x normalPlate:normalPlate selectedPlate:selectedPlate];
		[scroller addSubview:button];
		x += button.frame.size.width + kFolderChipGap;
	}

	scroller.contentSize = CGSizeMake(MAX(x, width), kFolderStripHeight);

	if (!background) {
		UIView *hair = [[UIView alloc] initWithFrame:
				CGRectMake(0, kFolderStripHeight - 0.5f, width, 0.5f)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		[strip addSubview:hair];
	}
	return strip;
}

- (NSArray *)folderStripEntries {
	NSMutableArray *entries = [NSMutableArray array];
	[entries addObject:@{@"title" : TGStr_ChatList_Tabs_AllChats(), @"folder" : @0}];
	for (id entry in [self folderList]) {
		NSDictionary *folder = TGReplyDictionary(entry);
		[entries addObject:@{@"title" : (TGReplyString(folder[@"title"]) ?: TGStr_ChatListFolder_DefaultTitle()),
			@"folder" : ([folder[@"id"] isKindOfClass:[NSNumber class]]
					? folder[@"id"]
					: @0)}];
	}
	return entries;
}

- (NSString *)folderStripCaptions {
	NSMutableString *out = [NSMutableString string];
	for (NSDictionary *entry in [self folderStripEntries]) {
		NSInteger listId = [entry[@"folder"] integerValue];
		[out appendFormat:@"%ld=%@;", (long)listId,
			[self unreadSuffixForList:(TGChatListId)(listId ?: TGChatListMain)]];
	}
	return out;
}

- (UIButton *)folderStripButtonForEntry:(NSDictionary *)entry
								   font:(UIFont *)font
								   left:(CGFloat)left
							normalPlate:(UIImage *)normalPlate
						  selectedPlate:(UIImage *)selectedPlate {
	NSInteger listId = [entry[@"folder"] integerValue];
	NSString *caption = [entry[@"title"] stringByAppendingString:
			[self unreadSuffixForList:(TGChatListId)(listId ?: TGChatListMain)]];
	BOOL selected = (listId == self.folderId);

	CGFloat textWidth = ceil([caption sizeWithFont:font].width);
	CGFloat buttonWidth = textWidth + kFolderChipPadding * 2;
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.exclusiveTouch = YES;
	button.adjustsImageWhenHighlighted = NO;
	button.frame = CGRectMake(left, (int)((kFolderStripHeight - kFolderChipHeight) / 2),
		buttonWidth, kFolderChipHeight);
	[button setBackgroundImage:(selected ? selectedPlate : normalPlate)
					  forState:UIControlStateNormal];
	[button setBackgroundImage:(selectedPlate ?: normalPlate)
					  forState:UIControlStateHighlighted];

	UILabel *label = [[UILabel alloc] initWithFrame:
			CGRectMake(kFolderChipPadding, 0, textWidth, kFolderChipHeight)];
	label.text = caption;
	label.font = font;
	label.textAlignment = TGLocalizedLeadingTextAlignment();
	label.backgroundColor = [UIColor clearColor];
	label.userInteractionEnabled = NO;
	[self styleFolderStripLabel:label selected:selected];
	[button addSubview:label];
	button.tag = listId;
	[button addTarget:self action:@selector(folderButtonTapped:)
		forControlEvents:UIControlEventTouchUpInside];
	[button addGestureRecognizer:[[UILongPressGestureRecognizer alloc]
									 initWithTarget:self
											 action:@selector(folderButtonHeld:)]];
	return button;
}

- (void)styleFolderStripLabel:(UILabel *)label selected:(BOOL)selected {
	if (selected) {
		label.textColor = [UIColor whiteColor];
		label.shadowColor = [UIColor colorWithRed:0x11 / 255.0f
											green:0x2e / 255.0f
											 blue:0x5c / 255.0f
											alpha:0.2f];
		label.shadowOffset = CGSizeMake(0, -1);
	} else {
		label.textColor = [UIColor colorWithRed:0x4a / 255.0f green:0x65 / 255.0f
										   blue:0x87 / 255.0f
										  alpha:1.0f];
		label.shadowColor = nil;
		label.shadowOffset = CGSizeZero;
	}
}

- (void)folderButtonHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;
	UIView *button = hold.view;
	if (!button)
		return;
	NSInteger listId = button.tag;

	UIView *host = self.navigationController.view ?: self.view;
	CGPoint where = [button.superview convertPoint:
			CGPointMake(CGRectGetMidX(button.frame), CGRectGetMaxY(button.frame))
											toView:host];

	NSArray *items = @[
		@{@"title" : TGStr_ChatList_Context_MarkAllAsRead(), @"icon" : @"chat"},
		@{@"title" : TGStr_ChatList_AddFolderFromLink(), @"icon" : @"folder"},
		@{@"title" : TGStr_ChatList_EditFolders(), @"icon" : @"folder"},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:host
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGChatListViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (choice == 0) {
						  [TGChatService markListAsRead:(TGChatListId)listId completion:^(TDError *error) {
						  	TGChatListViewController *innerSelf = weakSelf;
						  	if (!innerSelf)
						  		return;
						  	if (error) {
						  		[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_MarkAsRead() message:TGStr_ChatList_Context_MarkAsReadFailed() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
						  		return;
						  	}
						  	[innerSelf reload];
						  }];
					  } else if (choice == 1) {
						  [strongSelf askFolderInviteLink];
					  } else if (choice == 2) {
						  [strongSelf openFolderManagement];
					  }
				  }];
}

- (void)folderButtonTapped:(UIButton *)button {
	if (self.folderId == button.tag)
		return;
	self.folderId = button.tag;
	self.folderLimit = 60;
	[self applyTitleView];
	[self rebuildTableHeader];
	[self reload];
}

- (UIView *)storyTrayWithWidth:(CGFloat)width top:(CGFloat)top {
	UIView *band = [[UIView alloc] initWithFrame:CGRectMake(0, top, width, kStoryTrayHeight)];
	UIImage *plateImage = TGScopeBarBackgroundImage();
	if (plateImage) {
		UIImageView *plate = [[UIImageView alloc] initWithImage:plateImage];
		plate.frame = band.bounds;
		[band addSubview:plate];
	} else {
		band.backgroundColor = [UIColor colorWithRed:0xE4 / 255.0f green:0xE9 / 255.0f
												blue:0xF0 / 255.0f
											   alpha:1.0f];
	}

	UIScrollView *tray = [[UIScrollView alloc] initWithFrame:band.bounds];
	tray.backgroundColor = [UIColor clearColor];
	tray.showsHorizontalScrollIndicator = NO;
	[band addSubview:tray];

	CGFloat x = 8;
	for (NSInteger i = 0; i < self.storyPosters.count; i++) {
		UIView *cell = [self storyTrayCellForPoster:self.storyPosters[i] index:i left:x];
		[tray addSubview:cell];
		x += kStoryCellWidth;
	}
	tray.contentSize = CGSizeMake(x + 8, kStoryTrayHeight);

	if (!plateImage) {
		UIView *hair = [[UIView alloc] initWithFrame:
				CGRectMake(0, kStoryTrayHeight - 0.5f, width, 0.5f)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		[band addSubview:hair];
	}
	return band;
}

- (UIView *)storyTrayCellForPoster:(NSDictionary *)poster index:(NSUInteger)index left:(CGFloat)x {
	TGTheme *theme = [TGTheme shared];
	BOOL unread = [poster[@"unread"] boolValue];

	UIView *cell = [[UIView alloc] initWithFrame:CGRectMake(x, 0, kStoryCellWidth, kStoryTrayHeight)];
	cell.backgroundColor = [UIColor clearColor];
	cell.tag = (NSInteger)index;

	UIView *ring = [[UIView alloc] initWithFrame:CGRectMake(4, 4, kStoryAvatar + 4, kStoryAvatar + 4)];
	ring.backgroundColor = [UIColor clearColor];
	ring.layer.cornerRadius = 7;
	ring.layer.borderWidth = 2;
	ring.layer.borderColor = unread
		? [theme accentColour].CGColor
		: [UIColor colorWithRed:0xC3 / 255.0f green:0xCB / 255.0f
						   blue:0xD6 / 255.0f
						  alpha:1.0f]
			  .CGColor;
	[cell addSubview:ring];

	UIImageView *avatar = [[UIImageView alloc] initWithFrame:
			CGRectMake(6, 6, kStoryAvatar, kStoryAvatar)];
	avatar.layer.cornerRadius = 5;
	avatar.clipsToBounds = YES;
	avatar.contentMode = UIViewContentModeScaleAspectFill;
	NSString *posterKey = TGAvatarKeyForPoster(poster);
	UIImage *photo = posterKey.length ? self.avatars[posterKey] : nil;
	if (!photo) {
		NSString *title = TGReplyString(poster[@"title"]);
		NSString *initial = title.length ? TGSafeFirstCharacter(title).uppercaseString : @"?";
		photo = [TGIcons avatarWithInitials:initial
									   size:kStoryAvatar
								   colourId:[poster[@"chatId"] longLongValue]];
	}
	avatar.image = photo;
	[cell addSubview:avatar];

	UILabel *name = [[TGEmojiLabel alloc] initWithFrame:CGRectMake(0, 64, kStoryCellWidth, 13)];
	name.backgroundColor = [UIColor clearColor];
	name.font = [UIFont systemFontOfSize:11];
	name.textAlignment = NSTextAlignmentCenter;
	name.lineBreakMode = NSLineBreakByTruncatingTail;
	name.textColor = unread ? [theme primaryTextColour] : [theme secondaryTextColour];
	name.text = TGReplyString(poster[@"title"]);
	[cell addSubview:name];

	[cell addGestureRecognizer:[[UITapGestureRecognizer alloc]
								   initWithTarget:self
										   action:@selector(storyCellTapped:)]];
	return cell;
}

- (void)storyCellTapped:(UITapGestureRecognizer *)tap {
	NSInteger index = tap.view.tag;
	if (index < 0 || index >= (NSInteger)self.storyPosters.count)
		return;

	NSDictionary *poster = self.storyPosters[index];
	int64_t chatId = [poster[@"chatId"] longLongValue];
	if (!chatId)
		return;
	[TGStoriesViewController openStoriesForChat:chatId
										   name:TGReplyString(poster[@"title"])
										   from:self];
}

- (void)loadActiveStoriesForPosters {
	__weak typeof(self) weakSelf = self;
	[TGStoryService loadActiveStoriesArchived:NO completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || error == nil)
			return;
		strongSelf.lastStorySweep = 0;
	}];
}

- (void)refreshStoryPosters {
	if (self.showsArchive) {
		if (self.storyPosters.count) {
			self.storyPosters = nil;
			[self rebuildTableHeader];
		}
		return;
	}

	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - self.lastStorySweep < 20.0 &&
		(self.storyPosters || self.storyProbesPending > 0))
		return;
	self.lastStorySweep = now;

	NSArray *candidates = self.chats;
	if (candidates.count > 40)
		candidates = [candidates subarrayWithRange:NSMakeRange(0, 40)];

	NSMutableSet *probed = [NSMutableSet set];
	for (TDChat *chat in candidates)
		[probed addObject:@(chat.identifier)];
	NSMutableDictionary *kept = [NSMutableDictionary dictionary];
	for (NSNumber *known in self.storyPostersById) {
		if (![probed containsObject:known])
			kept[known] = self.storyPostersById[known];
	}

	self.storyPostersById = kept;
	self.storyProbesPending = 0;
	if (!candidates.count) {
		[self commitStoryPosters];
		return;
	}

	[self loadActiveStoriesForPosters];
	[self commitStoryPosters];
}

- (void)commitStoryPosters {
	NSArray *sorted = [self.storyPostersById.allValues sortedArrayUsingComparator:
			^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
				BOOL unreadA = [a[@"unread"] boolValue];
				BOOL unreadB = [b[@"unread"] boolValue];
				if (unreadA != unreadB)
					return unreadA ? NSOrderedAscending : NSOrderedDescending;
				long long orderA = [a[@"order"] longLongValue];
				long long orderB = [b[@"order"] longLongValue];
				if (orderA == orderB)
					return NSOrderedSame;
				return orderA > orderB ? NSOrderedAscending : NSOrderedDescending;
			}];

	BOOL had = self.storyPosters.count > 0;
	self.storyPosters = sorted;
	if (had || sorted.count)
		[self rebuildTableHeader];
}

- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar {
	TGSearchViewController *search = [[TGSearchViewController alloc] init];
	search.archiveOnly = self.showsArchive;
	[self.navigationController pushViewController:search animated:YES];
	return NO;
}

- (void)styleSearchBar {
	TGTheme *theme = [TGTheme shared];
	self.searchBar.barStyle = UIBarStyleDefault;
	if ([self.searchBar respondsToSelector:@selector(setBackgroundImage:)]) {
		[self.searchBar setBackgroundImage:[UIImage imageNamed:@"SearchBarBackground.png"]];
	}
	if ([self.searchBar respondsToSelector:@selector(setBarTintColor:)]) {
		self.searchBar.barTintColor = [theme listBackgroundColour];
		[self.searchBar tg_setTintColor:[theme accentColour]];
	} else {
		[self.searchBar tg_setTintColor:[UIColor colorWithWhite:0.68f alpha:1.0f]];
	}
}

- (BOOL)splitLayoutActive {
	return [RootViewController isSplitLayoutActive];
}

- (void)presentChatController:(UIViewController *)controller {
	if (![self splitLayoutActive]) {
		[self.navigationController pushViewController:controller animated:YES];
		return;
	}
	if (![RootViewController presentInDetail:controller])
		[self.navigationController pushViewController:controller animated:YES];
}

- (void)openSavedMessages {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;
	if ([TGPreferences savedMessagesShowsTopics]) {
		[self.navigationController pushViewController:
				[[TGSavedMessagesViewController alloc] init]
											 animated:YES];
		return;
	}
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGSavedMessagesTitle();
	[self presentChatController:vc];
}

- (void)composeTapped:(UIView *)source {
	[self anchorSheetToView:source];
	[self closeOpenSwipeCellAnimated:NO];
	self.sheetItems = @[
		@{@"kind" : @"newMessage", @"title" : TGStr_Compose_NewMessage()},
		@{@"kind" : @"addStory", @"title" : TGStr_StoryFeed_ContextAddStory()},
	];
	[self presentSheetForItemsWithTitle:TGStr_VoiceOver_Navigation_Compose() cancelTitle:TGStr_Common_Cancel()];
}

- (void)startNewMessage {
	TGContactsViewController *contacts = [[TGContactsViewController alloc] init];
	contacts.title = TGStr_Compose_NewMessage();
	contacts.pickerMode = YES;
	[self.navigationController pushViewController:contacts animated:YES];
}

- (void)reload {
	[self.secretStatusesRequested minusSet:self.secretStatusesFailed];
	[self.secretStatusesFailed removeAllObjects];
	static BOOL firstScreenBuilt = NO;
	static const NSInteger kFirstScreenExtraRows = 4;
	if (self.interactiveMoveInProgress) {
		self.reloadPendingAfterInteractiveMove = YES;
		return;
	}
	self.openSwipeCell = nil;
	[self reportFirstRows];
	[self refreshUnconfirmedSession];
	if (self.showsArchive) {
		self.chats = [TGSettingsService archivedChats];
		[self refreshScreen];
		[self pinHeaderIfSearchBarClipped];
		[self applyInitialScrollOffset];
		[self fetchMissingAvatars];
		[self refreshUnreadCounters];
		return;
	}

	if (self.folderId != 0) {
		__weak typeof(self) weakSelf = self;
		NSInteger requested = self.folderId;
		[TGChatService chatsInList:(TGChatListId)self.folderId limit:self.folderLimit
							completion:^(NSArray *reply, TDError *error) {
								TGChatListViewController *strongSelf = weakSelf;
								if (!strongSelf || strongSelf.folderId != requested)
									return;
								strongSelf.loadingMore = NO;
								if (error) {
									strongSelf.loadErrorText = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
										[strongSelf refreshScreen];
									return;
								}
								strongSelf.loadErrorText = nil;
									strongSelf.chats = reply;
								[strongSelf refreshScreen];
								[strongSelf pinHeaderIfSearchBarClipped];
								[strongSelf refreshUnreadCounters];
								[strongSelf rebuildTableHeader];
								[strongSelf fetchMissingAvatars];
								[strongSelf refreshStoryPosters];
								[strongSelf refreshFolderNewChats];
								[strongSelf pumpFolderIfEmpty:requested];
							}];
		return;
	}

	self.chats = [TGSettingsService chats];
	self.loadingMore = NO;
	BOOL firstScreen = !firstScreenBuilt;
	firstScreenBuilt = YES;
	NSInteger rowLimit = (NSInteger)ceil(self.tableView.bounds.size.height / kRowHeight) + kFirstScreenExtraRows;
	BOOL windowed = firstScreen && (NSInteger)self.chats.count > rowLimit;
	if (windowed)
		self.firstScreenRowLimit = rowLimit;
	if (!self.showsArchive) {
		[self loadCachedAvatarsForFirstFrame];
		[self warmAvatarPlaceholders];
	}
	CFAbsoluteTime screenStarted = CFAbsoluteTimeGetCurrent();
	[self refreshScreen];
	if (firstScreen) {
		TGMarkLaunchStage([NSString stringWithFormat:@"first chat screen built: %lu rows in %.1f ms",
			(unsigned long)(windowed ? rowLimit : (NSInteger)self.chats.count),
			(CFAbsoluteTimeGetCurrent() - screenStarted) * 1000.0]);
	}
	if (windowed) {
		__weak typeof(self) weakSelf = self;
		[CATransaction begin];
		[CATransaction setCompletionBlock:^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.firstScreenRowLimit = 0;
			[strongSelf refreshScreen];
		}];
		[CATransaction commit];
	}
	[self pinHeaderIfSearchBarClipped];
	[self refreshUnreadCounters];
	[self rebuildTableHeader];
	[self fetchMissingAvatars];
	[self refreshStoryPosters];
	[self refreshFolderNewChats];
}

- (void)pumpFolderIfEmpty:(NSInteger)folderId {
	if (folderId == 0 || self.chats.count > 0)
		return;
	if ([self.foldersPumped containsObject:@(folderId)])
		return;
	[self.foldersPumped addObject:@(folderId)];
	[TGChatService loadMoreChatsInList:(TGChatListId)folderId limit:self.folderLimit];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kChatListDeferredActionDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (strongSelf && strongSelf.folderId == folderId)
				[strongSelf reload];
		});
}

- (void)refreshUnreadCounters {
	TGClient *client = [TGClient shared];
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	BOOL countChats = [TGPreferences badgeCountsUnreadChats];
	NSString *messagesKey = TGUnreadSummaryKeyForBadge(countChats, includeMuted);
	if (![self.listUnreadIsNative containsObject:@(TGChatListMain)]) {
		NSDictionary *main = TGReplyDictionary([TGChatService unreadSummaryForList:TGChatListMain]);
		if ([main[messagesKey] isKindOfClass:[NSNumber class]])
			self.listUnread[@(TGChatListMain)] = main[messagesKey];
	}
	if (![self.listUnreadIsNative containsObject:@(TGChatListArchive)]) {
		NSDictionary *archive = TGReplyDictionary([TGChatService unreadSummaryForList:TGChatListArchive]);
		if ([archive[messagesKey] isKindOfClass:[NSNumber class]])
			self.listUnread[@(TGChatListArchive)] = archive[messagesKey];
	}

	static NSTimeInterval lastFolderSweep = 0;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - lastFolderSweep < 5.0)
		return;
	lastFolderSweep = now;

	__weak typeof(self) weakSelf = self;
	for (id entry in (TGReplyArray(client.folders))) {
		NSDictionary *folder = TGReplyDictionary(entry);
		NSInteger listId = [folder[@"id"] integerValue];
		if (listId == 0)
			continue;
		if ([self.listUnreadIsNative containsObject:@(listId)])
			continue;
		[TGChatService chatsInList:(TGChatListId)listId limit:100 completion:^(NSArray *reply, TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			if ([strongSelf.listUnreadIsNative containsObject:@(listId)])
				return;
			NSInteger total = [TGChatService unreadBadgeCountForChats:(TGReplyArray(reply))
															  countsChats:countChats
															includesMuted:includeMuted];
			if ([strongSelf.listUnread[@(listId)] integerValue] == total)
				return;
			strongSelf.listUnread[@(listId)] = @(total);
			[strongSelf rebuildTableHeader];
		}];
	}
}

- (void)handleUnreadMessageCountUpdate:(TGUnreadMessageCountDidChangePayload *)payload {
	NSNumber *listIdNumber = @(payload.listId);
	if ([TGPreferences badgeCountsUnreadChats])
		return;
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	NSNumber *count = @(includeMuted ? payload.unreadCount : payload.unmutedUnreadCount);
	[self.listUnreadIsNative addObject:listIdNumber];
	if ([self.listUnread[listIdNumber] isEqual:count])
		return;
	self.listUnread[listIdNumber] = count;
	[self rebuildTableHeader];
}

- (void)handleUnreadChatCountUpdate:(TGUnreadChatCountDidChangePayload *)payload {
	NSNumber *listIdNumber = @(payload.listId);
	if (![TGPreferences badgeCountsUnreadChats])
		return;
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	NSNumber *count = @(includeMuted ? payload.unreadChats : payload.unmutedUnreadChats);
	[self.listUnreadIsNative addObject:listIdNumber];
	if ([self.listUnread[listIdNumber] isEqual:count])
		return;
	self.listUnread[listIdNumber] = count;
	[self rebuildTableHeader];
}

- (NSString *)unreadSuffixForList:(TGChatListId)list {
	NSInteger count = [self.listUnread[@(list)] integerValue];
	if (count <= 0)
		return @"";
	return [NSString stringWithFormat:@"  (%ld)", (long)count];
}

- (void)loadMoreIfNeeded {
	if (self.searchResults || self.loadingMore)
		return;
	UITableView *table = self.tableView;
	CGFloat bottom = table.contentOffset.y + table.bounds.size.height;
	if (table.contentSize.height <= 0 || bottom < table.contentSize.height - kRowHeight * 2)
		return;

	[self requestMoreChats];
}

- (BOOL)hasLoadError {
	return self.loadErrorText != nil && self.chats.count > 0;
}

- (void)retryLoadMore {
	self.loadErrorText = nil;
	[self requestMoreChats];
}

- (void)requestMoreChats {
	self.loadingMore = YES;
	if (self.folderId != 0) {
		if ((NSInteger)self.chats.count < self.folderLimit) {
			self.loadingMore = NO;
			return;
		}
		self.folderLimit += 60;
		[TGChatService loadMoreChatsInList:(TGChatListId)self.folderId limit:60 completion:[self moreChatsCompletion]];
		[self reload];
		return;
	}
	[TGChatService loadMoreChatsInList:[self currentListId] limit:60 completion:[self moreChatsCompletion]];
}

- (void (^)(TDError *))moreChatsCompletion {
	__weak typeof(self) weakSelf = self;
	return ^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadingMore = NO;
		strongSelf.loadErrorText = error ? TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) : nil;
		[strongSelf reload];
	};
}

- (NSArray *)headerRows {
	return @[];
}

- (void)openArchive {
	TGChatListViewController *archive = [[TGChatListViewController alloc] init];
	archive.showsArchive = YES;
	[self.navigationController pushViewController:archive animated:YES];
}

- (TGChatListId)currentListId {
	if (self.showsArchive)
		return TGChatListArchive;
	if (self.folderId != 0)
		return (TGChatListId)self.folderId;
	return TGChatListMain;
}

- (void)presentSheet:(UIActionSheet *)sheet {
	UITabBar *tabBar = [self.tabBarController isKindOfClass:UITabBarController.class]
		? self.tabBarController.tabBar
		: nil;
	if (tabBar && UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad)
		[sheet showFromTabBar:tabBar];
	else
		[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)anchorSheetToView:(UIView *)view {
	self.sheetAnchorRect = [view convertRect:view.bounds toView:self.view];
}

- (void)anchorSheetToRowAtIndexPath:(NSIndexPath *)path {
	self.sheetAnchorRect = [self.tableView convertRect:[self.tableView rectForRowAtIndexPath:path] toView:self.view];
}

- (void)anchorSheetToRowWithIdentifier:(NSString *)identifier {
	self.sheetAnchorRect = [self.tableView convertRect:[self rectForRowWithIdentifier:identifier] toView:self.view];
}

- (void)presentSheetForItemsWithTitle:(NSString *)title cancelTitle:(NSString *)cancelTitle {
	NSMutableArray *otherTitles = [NSMutableArray array];
	for (NSDictionary *item in self.sheetItems)
		[otherTitles addObject:item[@"title"]];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:cancelTitle
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = 1;
	[self presentSheet:sheet];
}

- (void)foldersTapped:(UIView *)source {
	[self anchorSheetToView:source];
	NSArray *folders = [self folderList];

	NSMutableArray *items = [NSMutableArray array];
	[items addObject:@{@"kind" : @"list",
		@"title" : [NSString stringWithFormat:@"%@%@%@",
			(self.folderId == 0 ? @"✓ " : @""),
			TGStr_ChatList_Tabs_AllChats(),
			[self unreadSuffixForList:TGChatListMain]],
		@"folder" : @0}];
	for (id entry in folders) {
		NSDictionary *f = TGReplyDictionary(entry);
		NSInteger listId = [f[@"id"] integerValue];
		if (!listId)
			continue;
		NSString *name = TGReplyString(f[@"title"]) ?: TGStr_ChatListFolder_DefaultTitle();
		[items addObject:@{@"kind" : @"list",
			@"title" : [NSString stringWithFormat:@"%@%@%@",
				(self.folderId == listId ? @"✓ " : @""), name,
				[self unreadSuffixForList:(TGChatListId)listId]],
			@"folder" : @(listId)}];
	}
	[items addObject:@{@"kind" : @"folderLink", @"title" : TGStr_ChatList_AddFolderFromLink()}];
	[items addObject:@{@"kind" : @"editFolders", @"title" : TGStr_ChatList_EditFolders()}];
	self.sheetItems = items;

	NSString *sheetTitle = TGStr_ChatList_ThisAccountHasNoChatFolders();
	if (folders.count)
		sheetTitle = TGStr_ChatListFolder_SelectorTitle();
	[self presentSheetForItemsWithTitle:sheetTitle cancelTitle:TGStr_Common_Cancel()];
}

- (void)listOptionsTapped {
	self.sheetItems = @[
		@{@"kind" : @"markAllRead", @"title" : TGStr_ChatList_Context_MarkAllAsRead()},
	];

	[self presentSheetForItemsWithTitle:[self defaultTitle] cancelTitle:TGStr_Common_Cancel()];
}

- (void)actionsTapped {
	[self closeOpenSwipeCellAnimated:NO];
	if (self.showsArchive) {
		[self archiveOptionsTapped];
		return;
	}
	[self listOptionsTapped];
}

- (void)addStory {
	__weak typeof(self) weakSelf = self;
	[TGStoryComposer presentFrom:self anchor:[self.view convertRect:self.sheetAnchorRect toView:nil] completion:^(BOOL posted) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || !posted)
			return;
		strongSelf.lastStorySweep = 0;
		[TGStoryService loadActiveStoriesArchived:NO completion:^(TDError *error) {
			TGChatListViewController *innerSelf = weakSelf;
			if (!innerSelf || error == nil)
				return;
			innerSelf.lastStorySweep = 0;
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_LoadStories() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
		}];
		[strongSelf refreshStoryPosters];
	}];
}

- (void)openFolderManagement {
	TGFolderListViewController *folders = [[TGFolderListViewController alloc] init];
	[self.navigationController pushViewController:folders animated:YES];
}

- (void)markCurrentListAsRead {
	__weak typeof(self) weakSelf = self;
	[TGChatService markListAsRead:[self currentListId] completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_MarkAsRead() message:TGStr_ChatList_Context_MarkAsReadFailed() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)archiveOptionsTapped {
	self.sheetItems = @[
		@{@"kind" : @"markAllRead", @"title" : TGStr_ChatList_Context_MarkAllAsRead()},
		@{@"kind" : @"archiveSettings", @"title" : TGStr_ChatList_Archive_ContextSettings()},
	];
	[self presentSheetForItemsWithTitle:TGStr_ChatList_ArchivedChatsTitle() cancelTitle:TGStr_Common_Cancel()];
}

- (void)showArchiveSettings {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService archiveSettingsWithCompletion:^(NSDictionary *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.archiveSettings = TGReplyDictionary(reply) ?: @{};

		NSArray *keys = @[ @"archiveUnknownSenders", @"keepUnmutedArchived", @"keepFoldersArchived" ];
		NSArray *names = @[ TGStr_ChatList_Archive_ToggleArchiveUnknown(),
			TGStr_ChatList_Archive_ToggleKeepUnmutedArchived(),
			TGStr_ChatList_Archive_ToggleKeepFoldersArchived() ];
		NSMutableArray *items = [NSMutableArray array];
		for (NSInteger i = 0; i < keys.count; i++) {
			BOOL on = [strongSelf.archiveSettings[keys[i]] boolValue];
			[items addObject:@{@"kind" : @"toggleArchive",
				@"key" : keys[i],
				@"title" : [NSString stringWithFormat:@"%@%@",
					(on ? @"✓ " : @""), names[i]]}];
		}
		strongSelf.sheetItems = items;

		[strongSelf presentSheetForItemsWithTitle:TGStr_ChatList_Archive_ContextSettings() cancelTitle:TGStr_Common_Done()];
	}];
}

- (void)actionSheet:(UIActionSheet *)sheet didDismissWithButtonIndex:(NSInteger)index {
	if (sheet.tag == 2) {
		if (index == sheet.cancelButtonIndex) {
			self.chatPendingDeleteChoice = nil;
			return;
		}
		[self runChatDeleteChoiceAtIndex:index];
		return;
	}

	if (index == sheet.cancelButtonIndex)
		return;
	if (index < 0 || index >= (NSInteger)self.sheetItems.count)
		return;

	NSDictionary *item = self.sheetItems[index];
	NSString *kind = item[@"kind"];

	if ([kind isEqualToString:@"list"]) {
		[self showFolderFromSheetItem:item];
	} else if ([kind isEqualToString:@"markAllRead"]) {
		[self markCurrentListAsRead];
	} else if ([kind isEqualToString:@"editFolders"]) {
		[self openFolderManagement];
	} else if ([kind isEqualToString:@"newMessage"]) {
		[self startNewMessage];
	} else if ([kind isEqualToString:@"addStory"]) {
		[self addStory];
	} else if ([kind isEqualToString:@"folderLink"]) {
		[self askFolderInviteLink];
	} else if ([kind isEqualToString:@"archiveSettings"]) {
		[self showArchiveSettings];
	} else if ([kind isEqualToString:@"toggleArchive"]) {
		[self toggleArchiveSettingWithKey:item[@"key"]];
	}
}

- (void)showFolderFromSheetItem:(NSDictionary *)item {
	self.folderId = [item[@"folder"] integerValue];
	self.folderLimit = 60;
	[self applyTitleView];
	[self rebuildTableHeader];
	[self reload];
}

- (void)toggleArchiveSettingWithKey:(NSString *)key {
	static NSDictionary *flags = nil;
	if (!flags)
		flags = @{@"archiveUnknownSenders" : @(TGArchiveChatListFlagUnknownSenders),
			@"keepUnmutedArchived" : @(TGArchiveChatListFlagUnmutedChats),
			@"keepFoldersArchived" : @(TGArchiveChatListFlagFolderChats)};
	NSNumber *flag = flags[key];
	if (!flag)
		return;

	BOOL on = ![self.archiveSettings[key] boolValue];
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setArchiveChatListFlag:(TGArchiveChatListFlag)flag.integerValue on:on
								   completion:^(TDError *error) {
									   (void)error;
									   TGChatListViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   [strongSelf showArchiveSettings];
								   }];
}

static UIImage *TGRoundedAvatarImageOfSide(UIImage *source, CGFloat side, CGFloat scale) {
	if (!source || side < 1)
		return source;
	CGSize size = source.size;
	if (size.width < 1 || size.height < 1)
		return source;
	CGRect box = CGRectMake(0, 0, side, side);
	UIImage *rounded = TGRenderImage(box.size, NO, scale, ^{
		[[UIBezierPath bezierPathWithRoundedRect:box
									cornerRadius:kAvatarRadius * side / kAvatar] addClip];
		CGFloat factor = MAX(side / size.width, side / size.height);
		CGSize drawn = CGSizeMake(size.width * factor, size.height * factor);
		[source drawInRect:CGRectMake((side - drawn.width) / 2,
							   (side - drawn.height) / 2,
							   drawn.width, drawn.height)];
	});
	return rounded ?: source;
}

static UIImage *TGRoundedAvatarImage(UIImage *source) {
	return TGRoundedAvatarImageOfSide(source, kAvatar, 0.0f);
}

static UIImage *TGRoundedMiniAvatarImage(UIImage *source) {
	if (!source)
		return source;
	CGSize size = source.size;
	CGFloat side = MIN(size.width, size.height);
	if (side < 1 || side >= kAvatar)
		return TGRoundedAvatarImage(source);
	return TGRoundedAvatarImageOfSide(source, side, source.scale);
}

- (void)dropAvatarForKey:(NSString *)avatarKey {
	if (!avatarKey.length)
		return;
	[self.avatars removeObjectForKey:avatarKey];
	[self.avatarsRequested removeObject:avatarKey];
	[self.avatarsFailedOnce removeObject:avatarKey];
	if ([self.avatarsInFlight containsObject:avatarKey]) {
		[self.avatarsInFlight removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}
}

- (void)evictAvatarsOutsideRows:(NSInteger)margin {
	if ((!self.avatars.count && !self.avatarMinis.count) || self.searchResults)
		return;
	if (![self.tableView indexPathsForVisibleRows].count)
		return;
	NSSet *keep = [self avatarKeysWithinRows:margin];
	for (NSString *avatarKey in [self.avatars.allKeys copy]) {
		if ([keep containsObject:avatarKey])
			continue;
		[self dropAvatarForKey:avatarKey];
	}

	NSSet *keepMinis = [self minithumbnailKeysWithinRows:margin];
	for (NSString *encoded in [self.avatarMinis.allKeys copy]) {
		if ([keepMinis containsObject:encoded])
			continue;
		[self.avatarMinis removeObjectForKey:encoded];
	}
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[self evictAvatarsOutsideRows:0];
}

- (NSSet *)avatarKeysWithinRows:(NSInteger)margin {
	NSMutableSet *wanted = [NSMutableSet set];
	for (TDChat *chat in [self chatsWithinRows:margin]) {
		NSString *avatarKey = TGAvatarKeyForChat(chat);
		if (avatarKey.length)
			[wanted addObject:avatarKey];
	}
	for (NSDictionary *poster in (self.storyPosters)) {
		NSString *avatarKey = TGAvatarKeyForPoster(poster);
		if (avatarKey.length)
			[wanted addObject:avatarKey];
	}
	return wanted;
}

- (NSSet *)minithumbnailKeysWithinRows:(NSInteger)margin {
	NSMutableSet *wanted = [NSMutableSet set];
	for (TDChat *chat in [self chatsWithinRows:margin]) {
		NSString *encoded = TGChatMinithumbnailBase64(chat);
		if ([encoded isKindOfClass:[NSString class]] && encoded.length)
			[wanted addObject:encoded];
	}
	return wanted;
}

- (NSSet *)avatarKeysWanted {
	return [self avatarKeysWithinRows:kAvatarPrefetchRows];
}

- (BOOL)storyPostersUseAvatarKey:(NSString *)avatarKey {
	for (NSDictionary *poster in (self.storyPosters))
		if ([avatarKey isEqualToString:(TGAvatarKeyForPoster(poster))])
			return YES;
	return NO;
}

- (TDChat *)chatShownByCell:(TGChatCell *)cell {
	long long chatId = cell.chatId;
	if (!chatId)
		return nil;
	for (TDChat *c in [self visibleChats]) {
		if (c.identifier == chatId)
			return c;
	}
	return nil;
}

- (void)applyArrivedAvatars:(NSSet *)avatarKeys {
	BOOL shownInRows = NO;
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	for (TDChat *c in [self visibleChats]) {
		if ([avatarKeys containsObject:(TGAvatarKeyForChat(c))] &&
			!TGChatIsSavedMessages(c, savedId)) {
			shownInRows = YES;
			break;
		}
	}
	BOOL storyPoster = NO;
	for (NSString *avatarKey in avatarKeys) {
		if ([self storyPostersUseAvatarKey:avatarKey]) {
			storyPoster = YES;
			break;
		}
	}
	if (shownInRows)
		[self refreshScreen];
	if (storyPoster)
		[self rebuildTableHeader];
}

- (void)applyArrivedAvatarForKey:(NSString *)avatarKey {
	if (!self.avatarArrivals) {
		__weak typeof(self) weakSelf = self;
		self.avatarArrivals = [[TGAvatarArrivalCoalescer alloc]
			initWithSchedule:^(dispatch_block_t block) {
				dispatch_async(dispatch_get_main_queue(), block);
			}
			flush:^(NSSet *avatarKeys) {
				[weakSelf applyArrivedAvatars:avatarKeys];
			}];
	}
	[self.avatarArrivals noteArrivalForKey:avatarKey];
}

- (void)reportFirstRows {
	static NSUInteger lastCount = 0;
	static NSTimeInterval firstSeen = 0;
	if (self.showsArchive)
		return;
	NSInteger count = [TGSettingsService chats].count;
	if (!count || count == lastCount)
		return;
	if (firstSeen <= 0)
		firstSeen = [NSDate timeIntervalSinceReferenceDate];
	if ([NSDate timeIntervalSinceReferenceDate] - firstSeen > 20.0)
		return;
	lastCount = count;
}

static NSString *TGAvatarDiskKey(NSString *avatarKey) {
	if (!avatarKey.length || [avatarKey hasPrefix:@"session"])
		return nil;
	return [NSString stringWithFormat:@"chatavatar_%@_%d", avatarKey, (int)kAvatar];
}

const NSTimeInterval kChatListDeferredActionDelay = 1.0;

NSString *TGAvatarKeyForChat(TDChat *chat) {
	NSString *stable = TGChatPhotoKey(chat);
	if (stable.length)
		return stable;
	NSNumber *fileId = TGChatPhotoFileId(chat, [TGSettingsService savedMessagesChatId]);
	if (fileId)
		return [NSString stringWithFormat:@"session%@", fileId];
	return nil;
}

static NSString *TGAvatarKeyForPoster(NSDictionary *poster) {
	NSNumber *fileId = poster[@"photoFileId"];
	if ([fileId isKindOfClass:[NSNumber class]])
		return [NSString stringWithFormat:@"session%@", fileId];
	return nil;
}

static CGFloat TGAvatarScale(void) {
	CGFloat scale = [UIScreen mainScreen].scale;
	return scale < 1.0f ? 1.0f : scale;
}

void TGChatListPrefetchFirstAvatars(NSArray<TDChat *> *chats) {
	NSUInteger limit = MIN(chats.count, (NSUInteger)(kAvatarPrefetchRows + 4));
	NSMutableArray *avatarKeys = [NSMutableArray arrayWithCapacity:limit];
	for (NSUInteger i = 0; i < limit; i++) {
		NSString *avatarKey = TGAvatarKeyForChat(chats[i]);
		if (TGAvatarDiskKey(avatarKey).length)
			[avatarKeys addObject:avatarKey];
	}
	CGFloat scale = TGAvatarScale();
	TGFirstAvatarStore *store = [TGFirstAvatarStore shared];
	@synchronized(store) {
		[store.pending addObjectsFromArray:avatarKeys];
	}
	dispatch_async(TGImageDecodeQueue(), ^{
		NSMutableDictionary *decoded = [NSMutableDictionary dictionaryWithCapacity:avatarKeys.count];
		@autoreleasepool {
			for (NSString *avatarKey in avatarKeys) {
				UIImage *cached = [TGDiskCache imageForKey:TGAvatarDiskKey(avatarKey) scale:scale];
				decoded[avatarKey] = TGRoundedAvatarImage(cached) ?: [NSNull null];
			}
		}
		NSArray *waiters = nil;
		@synchronized(store) {
			[store.images addEntriesFromDictionary:decoded];
			[store.pending removeAllObjects];
			store.finished = YES;
			waiters = [store.waiters copy];
			[store.waiters removeAllObjects];
		}
		for (dispatch_block_t block in waiters)
			dispatch_async(dispatch_get_main_queue(), block);
	});
}

static TGFirstAvatarLookupResult TGFirstAvatarLookup(NSString *avatarKey, UIImage **image) {
	TGFirstAvatarStore *store = [TGFirstAvatarStore shared];
	@synchronized(store) {
		id entry = store.images[avatarKey];
		if ([entry isKindOfClass:[UIImage class]]) {
			*image = entry;
			return TGFirstAvatarLookupReady;
		}
		if (!entry && [store.pending containsObject:avatarKey])
			return TGFirstAvatarLookupPending;
		return TGFirstAvatarLookupNone;
	}
}

static void TGFirstAvatarWhenPrefetched(dispatch_block_t block) {
	TGFirstAvatarStore *store = [TGFirstAvatarStore shared];
	@synchronized(store) {
		if (!store.finished) {
			[store.waiters addObject:[block copy]];
			return;
		}
	}
	dispatch_async(dispatch_get_main_queue(), block);
}

- (UIImage *)blurredAvatarPlaceholderForChat:(TDChat *)chat {
	NSString *encoded = TGChatMinithumbnailBase64(chat);
	if (![encoded isKindOfClass:[NSString class]] || !encoded.length)
		return nil;
	id cached = self.avatarMinis[encoded];
	if (cached)
		return [cached isKindOfClass:[UIImage class]] ? cached : nil;
	[self warmAvatarPlaceholders];
	return nil;
}

- (void)refreshScreenAfterFrame {
	if (self.refreshAfterFrameScheduled)
		return;
	self.refreshAfterFrameScheduled = YES;
	__weak typeof(self) weakSelf = self;
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshAfterFrameScheduled = NO;
		[strongSelf refreshScreen];
	}];
	[CATransaction commit];
}

- (void)warmAvatarPlaceholders {
	NSMutableArray *pending = [NSMutableArray array];
	for (TDChat *c in [self visibleChats]) {
		NSString *encoded = TGChatMinithumbnailBase64(c);
		if (![encoded isKindOfClass:[NSString class]] || !encoded.length)
			continue;
		if (self.avatarMinis[encoded])
			continue;
		self.avatarMinis[encoded] = [NSNull null];
		[pending addObject:encoded];
	}
	if (!pending.count)
		return;

	__weak typeof(self) weakSelf = self;
	dispatch_async(TGImageDecodeQueue(), ^{
		NSMutableDictionary *decoded = [NSMutableDictionary dictionary];
		@autoreleasepool {
			for (NSString *encoded in pending) {
				NSData *bytes = [TGFileDownloadService minithumbnailData:@{@"data" : encoded}];
				UIImage *image = bytes.length
					? TGRoundedMiniAvatarImage([UIImage imageWithData:bytes])
					: nil;
				if (image)
					decoded[encoded] = image;
			}
		}
		if (!decoded.count)
			return;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.avatarMinis addEntriesFromDictionary:decoded];
			[strongSelf refreshScreenAfterFrame];
		});
	});
}

- (NSNumber *)avatarFileIdForKey:(NSString *)avatarKey {
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	for (TDChat *c in [self visibleChats]) {
		if ([avatarKey isEqualToString:(TGAvatarKeyForChat(c))])
			return TGChatPhotoFileId(c, savedId);
	}
	for (NSDictionary *poster in (self.storyPosters)) {
		if ([avatarKey isEqualToString:(TGAvatarKeyForPoster(poster))])
			return poster[@"photoFileId"];
	}
	return nil;
}

- (void)startAvatarLoadForKey:(NSString *)avatarKey {
	[self.avatarsRequested addObject:avatarKey];
	[self.avatarsInFlight addObject:avatarKey];

	NSString *key = TGAvatarDiskKey(avatarKey);
	__weak typeof(self) weakSelf = self;
	dispatch_async(TGImageDecodeQueue(), ^{
		UIImage *cached = TGRoundedAvatarImage(
			[TGDiskCache imageForKey:key scale:TGAvatarScale()]);
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.avatarsRequested containsObject:avatarKey])
				return;
			if (!cached) {
				[strongSelf downloadAvatarForKey:avatarKey];
				return;
			}
			[strongSelf.avatarsInFlight removeObject:avatarKey];
			[strongSelf.avatarsFailedOnce removeObject:avatarKey];
			strongSelf.avatars[avatarKey] = cached;
			[strongSelf applyArrivedAvatarForKey:avatarKey];
		});
	});
}

- (void)loadCachedAvatarsForFirstFrame {
	if (self.warmedFirstFrameAvatars)
		return;
	self.warmedFirstFrameAvatars = YES;
	NSArray *rows = [self visibleChats];
	NSInteger limit = MIN(rows.count, (NSUInteger)(kAvatarPrefetchRows + 4));
	NSMutableSet *pending = [NSMutableSet set];
	for (NSInteger i = 0; i < limit; i++) {
		NSString *avatarKey = TGAvatarKeyForChat(rows[i]);
		if (!avatarKey.length || self.avatars[avatarKey])
			continue;
		UIImage *prepared = nil;
		TGFirstAvatarLookupResult result = TGFirstAvatarLookup(avatarKey, &prepared);
		if (result == TGFirstAvatarLookupNone)
			continue;
		[self.avatarsRequested addObject:avatarKey];
		if (result == TGFirstAvatarLookupPending) {
			[pending addObject:avatarKey];
			continue;
		}
		self.avatars[avatarKey] = prepared;
	}
	if (!pending.count)
		return;
	__weak typeof(self) weakSelf = self;
	TGFirstAvatarWhenPrefetched(^{
		[weakSelf applyPrefetchedAvatars:pending];
	});
}

- (void)applyPrefetchedAvatars:(NSSet *)avatarKeys {
	BOOL missed = NO;
	for (NSString *avatarKey in avatarKeys) {
		UIImage *prepared = nil;
		if (TGFirstAvatarLookup(avatarKey, &prepared) == TGFirstAvatarLookupReady) {
			if (self.avatars[avatarKey])
				continue;
			self.avatars[avatarKey] = prepared;
			[self applyArrivedAvatarForKey:avatarKey];
		} else if ([self.avatarsRequested containsObject:avatarKey]) {
			[self.avatarsRequested removeObject:avatarKey];
			missed = YES;
		}
	}
	if (missed)
		[self fetchMissingAvatars];
}

- (void)downloadAvatarForKey:(NSString *)avatarKey {
	NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
	if (![fileId isKindOfClass:[NSNumber class]]) {
		[self.avatarsInFlight removeObject:avatarKey];
		[self.avatarsRequested removeObject:avatarKey];
		return;
	}

	NSString *key = TGAvatarDiskKey(avatarKey);
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *reply) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.avatarsInFlight removeObject:avatarKey];

		NSString *path = TGReplyString(reply);
		if (!path.length) {
			[strongSelf avatarFailed:avatarKey];
			return;
		}

		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *img = nil;
			@autoreleasepool {
				img = TGDecodeSquareThumbnail(path, kAvatar);
			}
			if (img && key.length)
				[TGDiskCache storeImage:img forKey:key];
			img = TGRoundedAvatarImage(img);
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatListViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (!img) {
					[innerSelf avatarFailed:avatarKey];
					return;
				}
				[innerSelf.avatarsFailedOnce removeObject:avatarKey];
				innerSelf.avatars[avatarKey] = img;
				[innerSelf applyArrivedAvatarForKey:avatarKey];
			});
		});
	}];
}

- (void)avatarFailed:(NSString *)avatarKey {
	if (![self.avatarsRequested containsObject:avatarKey])
		return;
	if ([self.avatarsFailedOnce containsObject:avatarKey])
		return;
	[self.avatarsFailedOnce addObject:avatarKey];
	[self.avatarsRequested removeObject:avatarKey];
}

- (void)fetchMissingAvatars {
	self.lastAvatarSweep = [NSDate timeIntervalSinceReferenceDate];
	NSSet *wanted = [self avatarKeysWanted];

	for (NSString *avatarKey in [self.avatarsInFlight allObjects]) {
		if ([wanted containsObject:avatarKey])
			continue;
		[self.avatarsInFlight removeObject:avatarKey];
		[self.avatarsRequested removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}

	for (NSString *avatarKey in wanted) {
		if (self.avatars[avatarKey] || [self.avatarsRequested containsObject:avatarKey])
			continue;
		[self startAvatarLoadForKey:avatarKey];
	}

	[self evictAvatarsOutsideRows:kAvatarRetainRows];
}

- (void)fetchMissingAvatarsThrottled {
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - self.lastAvatarSweep < 0.15)
		return;
	[self fetchMissingAvatars];
}

UIColor *TGSecretChatColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:0x22 / 255.0f green:0x9a / 255.0f
								  blue:0x0a / 255.0f
								 alpha:1.0f];
	return colour;
}

- (NSString *)secretHandshakeTextForChat:(TDChat *)chat {
	if (self.searchResults)
		return nil;
	int64_t chatId = chat.identifier;
	if (!chatId || [TGContactsService secretChatIdForChat:chatId] == 0)
		return nil;

	NSNumber *key = @(chatId);
	NSString *cached = self.secretStatuses[key];
	if (cached)
		return cached.length ? cached : nil;
	if ([self.secretStatusesRequested containsObject:key])
		return nil;
	[self.secretStatusesRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGChatService secretChatStatusForChat:chatId completion:^(NSString *status, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *line = TGReplyString(status);
		if (error != nil || !line) {
			[strongSelf.secretStatusesFailed addObject:key];
			return;
		}
		strongSelf.secretStatuses[key] = line;
		if (line.length)
			[strongSelf refreshScreen];
	}];
	return nil;
}

- (void)secretChatStateNotificationReceived:(TGSecretChatStateDidChangePayload *)payload {
	int64_t secretId = payload.secretChatId;

	NSMutableSet *keys = [NSMutableSet setWithSet:self.secretStatusesRequested];
	[keys addObjectsFromArray:self.secretStatuses.allKeys];

	NSNumber *affectedKey = nil;
	for (NSNumber *key in keys) {
		if ([TGContactsService secretChatIdForChat:key.longLongValue] == secretId) {
			affectedKey = key;
			break;
		}
	}
	if (!affectedKey)
		return;

	[self.secretStatusesRequested removeObject:affectedKey];
	[self.secretStatusesFailed removeObject:affectedKey];
	[self.secretStatuses removeObjectForKey:affectedKey];
	[self refreshScreen];
}

static BOOL TGChatDateUses12Hour(void) {
	static BOOL twelve = NO;
	static BOOL asked = NO;
	if (!asked) {
		asked = YES;
		NSString *shape = [NSDateFormatter dateFormatFromTemplate:@"j" options:0 locale:[NSLocale currentLocale]];
		twelve = ([shape rangeOfString:@"a"].location != NSNotFound);
	}
	return twelve;
}

NSString *TGChatDateParts(NSTimeInterval unix, NSString **suffix, BOOL *bold) {
	if (suffix)
		*suffix = nil;
	if (bold)
		*bold = NO;
	if (unix <= 0)
		return @"";

	time_t then = (time_t)unix;
	time_t now = (time_t)[[NSDate date] timeIntervalSince1970];
	struct tm thenParts, nowParts;
	localtime_r(&then, &thenParts);
	localtime_r(&now, &nowParts);

	TGChatDateKind kind = TGChatDateKindForAge(thenParts.tm_year == nowParts.tm_year,
		nowParts.tm_yday - thenParts.tm_yday);
	if (kind == TGChatDateKindTime) {
		if (!TGChatDateUses12Hour())
			return [TGDateUtils stringForShortTime:(int)unix];
		if (bold)
			*bold = YES;
		if (suffix)
			*suffix = [@" " stringByAppendingString:
					[TGDateUtils stringForClockMarker:(int)unix]];
		return [TGDateUtils stringForShortTimeWithoutMarker:(int)unix];
	}
	if (kind == TGChatDateKindWeekday)
		return [TGDateUtils shortWeekdayNameForTmWday:thenParts.tm_wday];
	return [TGDateUtils stringForShortDate:(int)unix];
}

@end
