#import "TGProfileViewController+ListHandler.h"
#import "TGImagePresenter.h"
#import "TGProfileViewControllerInternal.h"
#import "TGStoryPostTarget.h"
#import "TGProfileListBridge.h"
#import "TGProfileModels.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>

@interface TGProfileViewController (ListHandlerInternal)

- (BOOL)isSongPlaying;
- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails;
- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty;

@end

@implementation TGProfileViewController (ListHandler)

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = [self profileTitle];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];
	if (self.chatId) {
		self.muted = [TGProfileService isChatMuted:self.chatId];
		self.translatable = [TGProfileService isChatTranslatable:self.chatId];
	}
	[self refreshStatus];
	[self loadDetails];
	[self loadMedia];
	[self loadProfileExtras];
	[self loadStoryPosting];
}

- (NSString *)profileTitle {
	if (self.chatId && [TGContactsService isSecretChat:self.chatId])
		return [NSString stringWithFormat:@"   %@", TGStr_SecretChat_Title()];
	if (!self.userId && self.chatId)
		return TGStr_GroupInfo_Title();
	return TGStr_UserInfo_Title();
}

- (BOOL)isGroupProfile {
	return self.userId == 0 && self.chatId != 0;
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileModels *container, NSError *error))completion {
	[self updateListModels];
	TGProfileModels *container = [[TGProfileModels alloc] init];
	container.details = self.list.detailsModels ?: @[];
	container.actions = self.list.actionsModels ?: @[];
	container.manage = self.list.manageModels ?: @[];
	container.members = self.list.membersModels ?: @[];
	container.photos = self.overlayPhotos ?: @[];
	completion(container, nil);
}

- (BOOL)isSongPlaying {
	return self.songPlayer.playing && self.songPlayerFileId == self.profileAudioInfo.audio.identifier;
}

- (CGFloat)detailContentWidth {
	CGFloat width = self.tableView.bounds.size.width;
	CGFloat inset = self.groupedInset > 0.5f ? self.groupedInset : 10;
	return MAX(80, width - inset * 2);
}

- (NSArray *)detailModels {
	NSMutableArray *models = [NSMutableArray array];
	CGFloat width = [self detailContentWidth];
	for (NSArray *pair in self.details) {
		TGProfileDetailItem *item = [TGProfileDetailItemBuilder itemFromPair:pair isSongPlaying:[self isSongPlaying]];
		if (!item)
			continue;
		NSString *value = pair.count > 1 ? pair[1] : nil;
		TGProfileDetailRowData *data = [[TGProfileDetailRowData alloc] init];
		data.item = item;
		data.textToCopy = value.length ? value : nil;
		NSString *identifier = [NSString stringWithFormat:@"detail-%@", pair.firstObject];
		CGFloat height = ceil(TGProfileDetailRowHeightForValue(item.valueText, [UIFont boldSystemFontOfSize:15], width));
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = identifier;
		model[@"title"] = item.labelText ?: @"";
		model[@"detail"] = item.valueText ?: @"";
		model[@"height"] = @((NSInteger)height);
		model[@"selectable"] = @(item.selectable);
		model[@"detailData"] = data;
		[models addObject:model];
	}
	NSArray *gifts = self.gifts;
	for (NSInteger index = 0; index < (NSInteger)gifts.count; index++) {
		NSArray *pair = @[ @"gift", [self detailGiftValueAtIndex:index] ];
		TGProfileDetailItem *item = [TGProfileDetailItemBuilder itemFromPair:pair isSongPlaying:[self isSongPlaying]];
		if (!item)
			continue;
		TGProfileDetailRowData *data = [[TGProfileDetailRowData alloc] init];
		data.item = item;
		CGFloat height = ceil(TGProfileDetailRowHeightForValue(item.valueText, [UIFont boldSystemFontOfSize:15], width));
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"gift-%ld", (long)index];
		model[@"title"] = item.labelText ?: @"";
		model[@"detail"] = item.valueText ?: @"";
		model[@"height"] = @((NSInteger)height);
		model[@"selectable"] = @(NO);
		model[@"detailData"] = data;
		[models addObject:model];
	}
	return models;
}

- (TGProfileButtonsRowData *)buttonsDataWithLeft:(NSDictionary *)left right:(NSDictionary *)right {
	TGProfileButtonsRowData *data = [[TGProfileButtonsRowData alloc] init];
	data.leftKey = left[@"action"];
	data.leftTitle = left[@"title"];
	data.leftEnabled = !TGProfileBool(left[@"disabled"]);
	data.rightKey = right[@"action"];
	data.rightTitle = right[@"title"];
	data.rightEnabled = right != nil && !TGProfileBool(right[@"disabled"]);
	__weak typeof(self) weakSelf = self;
	data.tapped = ^(NSString *key, UIView *anchor) {
		[weakSelf performActionNamed:key anchor:anchor];
	};
	return data;
}

- (NSArray *)actionModels {
	NSArray *items = [self actionItems];
	NSInteger rowCount = ((NSInteger)items.count + 1) / 2;
	NSMutableArray *models = [NSMutableArray array];
	for (NSInteger row = 0; row < rowCount; row++) {
		NSDictionary *left = items[row * 2];
		BOOL hasRight = row * 2 + 1 < (NSInteger)items.count;
		NSDictionary *right = hasRight ? items[row * 2 + 1] : nil;
		BOOL lastRow = row + 1 >= rowCount;
		NSInteger height = (NSInteger)(lastRow ? kButtonsRowHeight : kButtonsRowHeight + kButtonsRowGutter);
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"actions-%ld", (long)row];
		model[@"height"] = @(height);
		model[@"buttonsData"] = [self buttonsDataWithLeft:left right:right];
		[models addObject:model];
	}
	return models;
}

- (NSArray *)manageModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSArray *item in self.manageRows) {
		NSString *action = item.count > 1 ? item[1] : nil;
		NSString *title = item.count > 0 ? item[0] : nil;
		NSString *detail = item.count > 2 ? item[2] : nil;
		BOOL isSwitch = [action isEqualToString:@"viewastopics"];
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"manage-%@", action ?: @""];
		model[@"title"] = title ?: @"";
		model[@"detail"] = detail ?: @"";
		model[@"on"] = @(self.viewAsTopics);
		model[@"isSwitch"] = @(isSwitch);
		[models addObject:model];
	}
	return models;
}

- (NSArray *)memberModels {
	NSMutableArray *models = [NSMutableArray array];
	for (id member in self.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		int64_t userId = TGProfileInt64(member[@"id"]);
		NSString *name = TGProfileText(member[@"name"]) ?: TGProfileText([TGUserDisplayNameStore nameForUserId:userId]);
		TDChatMemberStatusKind status = [member[@"status"] integerValue];
		NSString *role = status == TDChatMemberStatusKindChatMemberStatusCreator ? @"owner"
			: (status == TDChatMemberStatusKindChatMemberStatusAdministrator ? @"admin" : @"");
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"key"] = [NSString stringWithFormat:@"member-%lld", userId];
		model[@"userId"] = @(userId);
		model[@"title"] = name ?: @"";
		model[@"detail"] = role;
		model[@"hasUser"] = @(userId != 0);
		[models addObject:model];
	}
	return models;
}

- (void)updateListModels {
	self.list.detailsModels = [self detailModels];
	self.list.actionsModels = [self actionModels];
	self.list.manageModels = [self manageModels];
	self.list.membersModels = [self memberModels];
}

- (void)refreshScreen {
	[self updateListModels];
	[super refreshScreen];
}

#pragma mark derived getters

- (BOOL)isPlain {
	return [self profileTableStyle] == TGTableStylePlain;
}

- (TGTableStyle)profileTableStyle {
	return TGTableStyleGrouped;
}

- (NSString *)pageTitle {
	return [self profileTitle];
}

- (NSString *)headerTitle {
	return TGProfileText(self.name) ?: @"";
}

- (NSString *)headerStatus {
	return self.headerStatusText ?: @"";
}

- (long long)headerStatusDate {
	return self.statusInfo.wasOnline;
}

- (NSString *)headerBadge {
	return self.headerBadgeGlyph ?: @"";
}

- (NSString *)headerBadgeTone {
	return self.headerBadgeToneName ?: @"normal";
}

- (id)headerBadgeImage {
	return self.headerBadgeImageValue;
}

- (id)headerBadgeAnimation {
	return self.headerBadgeAnimationValue;
}

- (BOOL)headerVariantIsGroup {
	return [self isGroupProfile];
}

- (long long)headerUserId {
	return self.userId;
}

- (long long)headerChatId {
	return self.chatId;
}

- (BOOL)headerIsChat {
	return self.userId == 0 && self.chatId != 0;
}

- (NSInteger)headerHeight {
	return [self isGroupProfile] ? (NSInteger)kGroupTitleContainerHeight : (NSInteger)kTitleContainerHeight;
}

- (BOOL)showsStory {
	return self.canPostStory;
}

- (BOOL)showsPersonal {
	return self.personalChatId != 0;
}

- (BOOL)showsManage {
	return self.manageRows.count > 0;
}

- (BOOL)showsMembers {
	return self.members.count > 0;
}

- (BOOL)showsDelete {
	return self.userId != 0 && self.contact;
}

- (id)storyData {
	NSDictionary *left = @{@"action": @"story", @"title": TGStr_Story_Privacy_PostStory()};
	return [self buttonsDataWithLeft:left right:nil];
}

- (NSString *)personalTitle {
	return self.personalChatTitle ?: TGStr_Channel_Setup_Title();
}

- (BOOL)notificationsVisible {
	return self.chatId != 0;
}

- (BOOL)notificationsOn {
	return !self.muted;
}

- (NSString *)sharedDetail {
	BOOL loaded = self.photosLoaded && self.filesLoaded;
	return loaded ? [NSString stringWithFormat:@"%lu", (unsigned long)(self.photoCount + self.fileCount)] : nil;
}

- (BOOL)sharedBusy {
	return !(self.photosLoaded && self.filesLoaded);
}

#pragma mark header bridge

- (NSString *)statusRowValueFor:(TDEmojiStatus *)status emoji:(NSString *)emoji {
	NSString *text = TGEmojiStatusGiftTitle(status);
	NSTimeInterval expires = status.expirationDate;
	if (expires > [[NSDate date] timeIntervalSince1970]) {
		NSString *until = TGStr_Channel_AdminLog_MessageRestrictedUntil([TGDateUtils stringForUntil:(int)expires]);
		text = text.length ? [NSString stringWithFormat:@"%@, %@", text, until] : until;
	}
	if (!text.length)
		return emoji;
	return [NSString stringWithFormat:@"%@  %@", text, (emoji ?: @"")];
}

- (void)applyEmojiStatus:(TDEmojiStatus *)status sticker:(TDSticker *)sticker {
	if (!status) {
		self.emojiStatusShown = NO;
		self.headerBadgeGlyph = nil;
		self.headerBadgeToneName = nil;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	self.emojiStatusShown = YES;
	BOOL isTgs = TGStickerIsAnimated(sticker);
	int64_t badgeId = isTgs ? TGStickerFileId(sticker) : 0;
	if (!badgeId)
		badgeId = TGStickerPreviewFileId(sticker);
	BOOL sameBadge = badgeId > 0 && self.badgeFileId == badgeId;
	if (!sameBadge) {
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
	}
	NSString *emoji = sticker.emoji;
	NSString *glyph = emoji ?: @"⭐";
	self.headerBadgeGlyph = (TGProfileCanRenderText(glyph) || TGEmojiTextNeedsSubstitution(glyph)) ? glyph : nil;
	self.headerBadgeToneName = nil;
	[self refreshScreen];
	NSString *statusValue = [self statusRowValueFor:status emoji:self.headerBadgeGlyph];
	self.emojiStatusDetail = statusValue.length ? statusValue : nil;
	[self setDetail:statusValue forLabel:@"status"];

	if (badgeId <= 0) {
		self.badgeFileId = 0;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	if (sameBadge)
		return;
	self.badgeFileId = badgeId;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:badgeId completion:^(NSString *path) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!path.length || !strongSelf || strongSelf.badgeFileId != badgeId)
			return;
		if (isTgs) {
			TGLottieView *lottie = [[TGLottieView alloc] initWithFrame:CGRectMake(0, 0, 18, 18)];
			if ([lottie loadTGSFile:path]) {
				[lottie play];
				strongSelf.headerBadgeAnimationValue = lottie;
				strongSelf.headerBadgeGlyph = nil;
				[strongSelf refreshScreen];
			}
			return;
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *image = TGDecodeSquareThumbnail(path, 18.0f);
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (weakSelf.badgeFileId != badgeId)
					return;
				weakSelf.headerBadgeImageValue = image;
				weakSelf.headerBadgeGlyph = nil;
				[weakSelf refreshScreen];
			});
		});
	}];
}

- (void)applyBotVerification:(TDBotVerification *)verification sticker:(TDSticker *)sticker {
	if (!verification || self.emojiStatusShown)
		return;
	int64_t badgeId = TGStickerPreviewFileId(sticker);
	BOOL sameBadge = badgeId > 0 && self.badgeFileId == badgeId;
	if (!sameBadge) {
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
	}
	NSString *emoji = sticker.emoji;
	NSString *glyph = emoji ?: @"✔";
	self.headerBadgeGlyph = (TGProfileCanRenderText(glyph) || TGEmojiTextNeedsSubstitution(glyph)) ? glyph : nil;
	self.headerBadgeToneName = nil;
	[self refreshScreen];

	NSString *botName = [TGContactsService nameForUserId:verification.botUserId];
	NSString *description = verification.customDescription.text;
	NSString *value = botName.length
		? TGStr_Profile_VerifiedByBot(botName)
		: TGStr_Profile_VerifiedByABot();
	if (description.length)
		value = [NSString stringWithFormat:@"%@ - %@", value, description];
	self.botVerificationDetail = value;
	[self setDetail:value forLabel:@"verified by"];

	if (badgeId <= 0) {
		self.badgeFileId = 0;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	if (sameBadge)
		return;
	self.badgeFileId = badgeId;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:badgeId completion:^(NSString *path) {
		if (!path.length || weakSelf.badgeFileId != badgeId)
			return;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *image = TGDecodeSquareThumbnail(path, 18.0f);
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (weakSelf.badgeFileId != badgeId)
					return;
				weakSelf.headerBadgeImageValue = image;
				weakSelf.headerBadgeGlyph = nil;
				[weakSelf refreshScreen];
			});
		});
	}];
}

- (void)toggleSongPlayback {
	long long fileId = self.profileAudioInfo.audio.identifier;
	if (!fileId)
		return;
	if (self.songPlayerFileId == fileId && self.songPlayer) {
		if (self.songPlayer.playing)
			[self.songPlayer pause];
		else
			[self.songPlayer play];
		[self refreshScreen];
		return;
	}
	if (self.songDownloading)
		return;
	self.songDownloading = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.songDownloading = NO;
		if (!path.length)
			return;
		NSError *error = nil;
		AVAudioPlayer *player = [[AVAudioPlayer alloc]
			initWithContentsOfURL:[NSURL fileURLWithPath:path]
							error:&error];
		if (!player || error) {
			[strongSelf showToast:TGStr_Toast_ProfileSongUnplayable()];
			return;
		}
		player.delegate = strongSelf;
		strongSelf.songPlayer = player;
		strongSelf.songPlayerFileId = fileId;
		[player play];
		[strongSelf refreshScreen];
	}];
}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
	if (player != self.songPlayer)
		return;
	[self refreshScreen];
}

- (void)loadProfileExtras {
	if (self.userId) {
		[self loadUserProfileExtras];
		return;
	}
	if (!self.chatId)
		return;
	[self loadChatProfileExtras];
}

- (void)reloadEmojiStatus {
	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForUser:self.userId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *error) {
		if (error != nil)
			return;
		[weakSelf applyEmojiStatus:status sticker:sticker];
		if (!status) {
			[TGContactsService botVerificationForUser:weakSelf.userId completion:^(TDBotVerification *verification, TDSticker *verificationSticker, TDError *verificationError) {
				[weakSelf applyBotVerification:verification sticker:verificationSticker];
			}];
		}
	}];
}

- (void)loadStoryPosting {
	__weak typeof(self) weakSelf = self;
	[TGProfileService chatsToPostStoriesWithCompletion:^(NSArray<TGStoryPostTarget *> *chats, TDError *error) {
		if (error != nil)
			return;
		int64_t match = 0;
		for (TGStoryPostTarget *chat in chats) {
			int64_t identifier = chat.chatId;
			if (!identifier)
				continue;
			if (identifier == weakSelf.chatId || (weakSelf.userId && identifier == weakSelf.userId)) {
				match = identifier;
				break;
			}
		}
		if (!match)
			return;
		weakSelf.storyChatId = match;
		weakSelf.canPostStory = YES;
		[weakSelf refreshScreen];
	}];
}

- (void)postStoryTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:@[ TGStr_Common_TakePhoto(),
						   TGStr_Common_ChoosePhoto() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 77;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)pickStoryPhotoFromCamera:(BOOL)camera {
	UIImagePickerControllerSourceType source = camera
		? UIImagePickerControllerSourceTypeCamera
		: UIImagePickerControllerSourceTypePhotoLibrary;
	if (![UIImagePickerController isSourceTypeAvailable:source]) {
		[self showToast:(camera ? TGStr_Toast_NoCamera()
						   : TGStr_Toast_NoPhotoLibrary())];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGImagePresenter presentPickerFrom:self sourceType:source mediaTypes:nil allowsEditing:NO
							 anchorRect:self.sheetAnchorRect inView:self.view
							 completion:^(NSDictionary *info) {
		[weakSelf handlePickedProfilePhotoInfo:info mode:kPickerModeStory];
	}];
}

- (void)askStoryPrivacy {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Story_Context_Privacy()
					  delegate:self
				   otherTitles:@[ TGStr_Group_Setup_WhoCanSendMessages_Everyone(),
						   TGStr_PrivacySettings_LastSeenContacts(),
						   TGStr_PrivacySettings_LastSeenCloseFriends() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 78;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)askStoryCaption {
	UIAlertView *caption = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_Conversation_InputTextCaptionPlaceholder()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Stars_Transaction_Reaction_Post(), nil];
	caption.tag = 79;
	caption.alertViewStyle = UIAlertViewStylePlainTextInput;
	[caption show];
}

- (void)postStoryWithCaption:(NSString *)caption {
	NSString *path = self.storyPath;
	if (!path.length || !self.storyChatId)
		return;
	self.storyPath = nil;
	[self showToast:TGStr_Story_Editor_Uploading()];
	__weak typeof(self) weakSelf = self;
	[TGStoryService
		postPhotoStoryAtPath:path
					  asChat:self.storyChatId
					 caption:(caption)
		privacy:self.storyPrivacy
		userIds:nil
		activePeriod:TGStoryPeriodDay
		areas:nil
				   toProfile:NO
				  progress:nil
				  completion:^(TDStory *story, TDError *error) {
					  BOOL posted = error == nil;
					  [weakSelf showToast:(posted
							  ? TGStr_Story_PostedToast()
							  : TGStr_Story_PostFailedToast())];
				  }];
}

- (void)loadUserProfileExtras {
	[self reloadEmojiStatus];
	[self refreshAccountBadges];
	__weak typeof(self) weakSelf = self;

	self.userProfileObserverToken = [TGUserProfileDidChange observeOnMainQueue:^(TGUserProfileDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.userId != strongSelf.userId)
			return;
		[strongSelf reloadEmojiStatus];
		[strongSelf loadContactFlags];
		[strongSelf refreshAccountBadges];
		[strongSelf loadFullUserProfile];
		[strongSelf refreshGiftEligibility];
		[strongSelf refreshStatus];
	}];

	self.userBlockedStateObserverToken = [TGUserBlockedStateDidChange observeOnMainQueue:^(TGUserBlockedStateDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.peerId != strongSelf.userId)
			return;
		[TGContactsService isUserBlocked:strongSelf.userId completion:^(BOOL blocked, TDError *error) {
			weakSelf.blocked = blocked;
			[weakSelf refreshScreen];
		}];
	}];

	[TGProfileService profileAudiosForUser:self.userId offset:0 limit:1
								completion:^(NSArray<TDAudio *> *audios, TDError *error) {
									TGProfileViewController *strongSelf = weakSelf;
									if (!strongSelf)
										return;
									TDAudio *first = audios.firstObject;
									strongSelf.profileAudioInfo = first;
									if (!first)
										return;
									NSString *title = TGProfileText(first.title);
									NSString *performer = TGProfileText(first.performer);
									NSString *value = (title.length && performer.length)
										? [NSString stringWithFormat:@"%@ - %@", performer, title]
										: (title.length ? title : (performer.length ? performer
												: TGStr_MediaPlayer_UnknownTrack()));
									[strongSelf setDetail:value forLabel:@"song"];
								}];

	[TGContactsService birthdateForUser:self.userId
							 completion:^(TDBirthdate *birthdate, TDError *error) {
								 if (!birthdate)
									 return;
								 NSString *text = TGProfileText(TGBirthdateText(birthdate));
								 if (!text)
									 return;
								 weakSelf.birthdayDetail = text;
								 [weakSelf setDetail:text forLabel:@"birthday"];
							 }];
	[TGContactsService personalChatForUser:self.userId
								completion:^(int64_t chatId, TDError *error) {
									if (!chatId)
										return;
									weakSelf.personalChatId = chatId;
									weakSelf.personalChatTitle = TGStr_Settings_PersonalChannelItem();
									[weakSelf refreshScreen];
									[TGChatService titleForChatId:chatId completion:^(NSString *title, TDError *error) {
										weakSelf.personalChatTitle = TGProfileText(title) ?: TGStr_Settings_PersonalChannelItem();
										[weakSelf refreshScreen];
									}];
								}];
	[self refreshGiftEligibility];
	[self avatarPressed];
}

- (void)refreshGiftEligibility {
	__weak typeof(self) weakSelf = self;
	[TGContactsService giftEligibilityForUser:self.userId
									completion:^(BOOL acceptsGifts, BOOL acceptsPremiumGift, TDError *error) {
										weakSelf.recipientAcceptsGifts = acceptsGifts;
										weakSelf.recipientAcceptsPremiumGift = acceptsPremiumGift;
									}];
}

- (void)reloadChatEmojiStatus {
	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForChat:self.chatId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *error) {
		if (error != nil)
			return;
		[weakSelf applyEmojiStatus:status sticker:sticker];
		if (!status) {
			[TGContactsService botVerificationForChat:weakSelf.chatId completion:^(TDBotVerification *verification, TDSticker *verificationSticker, TDError *verificationError) {
				[weakSelf applyBotVerification:verification sticker:verificationSticker];
			}];
		}
	}];
}

- (void)loadChatProfileExtras {
	[self reloadChatEmojiStatus];
	[self refreshAccountBadges];

	__weak typeof(self) weakSelf = self;
	self.chatEmojiStatusObserverToken = [TGChatEmojiStatusDidChange observeOnMainQueue:^(TGChatEmojiStatusDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		[strongSelf reloadChatEmojiStatus];
	}];

	self.chatVerificationObserverToken = [TGChatPermissionsDidChange observeOnMainQueue:^(TGChatPermissionsDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId && payload.chatId.longLongValue != strongSelf.chatId)
			return;
		[strongSelf refreshAccountBadges];
	}];

	self.chatOnlineMemberCountObserverToken = [TGChatOnlineMemberCountDidChange observeOnMainQueue:^(TGChatOnlineMemberCountDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		[strongSelf applyLiveOnlineMemberCount:payload.onlineMemberCount];
	}];

	self.chatSlowModeDelayObserverToken = [TGChatSlowModeDelayDidChange observeOnMainQueue:^(TGChatSlowModeDelayDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		[strongSelf applyLiveSlowModeDelay:payload.slowModeDelay];
	}];

	self.chatPendingJoinRequestsObserverToken = [TGChatPendingJoinRequestsDidChange observeOnMainQueue:^(TGChatPendingJoinRequestsDidChangePayload *payload) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		if (!payload.pendingJoinRequests) {
			[strongSelf loadManagement];
			return;
		}
		[strongSelf applyLivePendingJoinRequestsCount:payload.pendingJoinRequests.totalCount];
	}];
}

- (void)applyLiveOnlineMemberCount:(NSInteger)online {
	if (self.memberCount <= 0)
		return;
	NSString *membersText = TGStr_Conversation_StatusMembers(self.memberCount);
	NSString *onlineText = TGStr_Conversation_StatusOnline(online);
	self.headerStatusText = online > 0
		? [NSString stringWithFormat:@"%@, %@", membersText, onlineText]
		: membersText;
	[self refreshScreen];
}

- (void)applyLiveSlowModeDelay:(NSInteger)delay {
	if (self.userId || !self.managementLoaded)
		return;
	self.slowModeDelayKnown = YES;
	self.slowModeDelay = delay;
	[self rebuildManageRows];
}

- (void)applyLivePendingJoinRequestsCount:(NSInteger)count {
	if (self.userId || !self.managementLoaded)
		return;
	self.pendingJoinRequestsKnown = YES;
	self.pendingJoinRequests = count;
	[self rebuildManageRows];
}

- (void)refreshAccountBadges {
	__weak typeof(self) weakSelf = self;
	if (self.userId) {
		[TGContactsService badgesForUser:self.userId completion:^(TGPeerBadges *badges) {
			[weakSelf applyAccountBadges:badges];
		}];
		return;
	}
	if (!self.chatId)
		return;
	[TGContactsService badgesForChat:self.chatId completion:^(TGPeerBadges *badges) {
		[weakSelf applyAccountBadges:badges];
	}];
}

- (void)applyAccountBadges:(TGPeerBadges *)badges {
	if (!badges || self.emojiStatusShown)
		return;
	NSString *mark = nil;
	NSString *tone = @"normal";
	if (badges.isScam) {
		mark = TGStr_Message_ScamAccount().uppercaseString;
		tone = @"danger";
	} else if (badges.isFake) {
		mark = TGStr_Message_FakeAccount().uppercaseString;
		tone = @"danger";
	} else if (badges.isVerified) {
		mark = @"✓";
		tone = @"accent";
	}
	if (!mark)
		return;
	self.headerBadgeGlyph = mark;
	self.headerBadgeToneName = tone;
	self.headerBadgeImageValue = nil;
	self.headerBadgeAnimationValue = nil;
	[self refreshScreen];
}

- (void)setDetail:(NSString *)value forLabel:(NSString *)label {
	NSMutableArray *rows = [self.details mutableCopy] ?: [NSMutableArray array];
	BOOL replaced = NO;
	for (NSInteger i = 0; i < rows.count; i++) {
		NSArray *pair = rows[i];
		if (pair.count > 0 && [pair[0] isEqualToString:label]) {
			rows[i] = @[ label, value ];
			replaced = YES;
			break;
		}
	}
	if (!replaced)
		[rows addObject:@[ label, value ]];
	self.details = rows;
	[self refreshScreen];
}

- (void)refreshStatus {
	__weak typeof(self) weakSelf = self;
	if (self.userId) {
		[TGContactsService statusInfoForUser:self.userId completion:^(TGUserPresence *info) {
			NSString *text = TGProfileText(info.text);
			if (info)
				weakSelf.statusInfo = info;
			long long wasOnline = info.wasOnline;
			NSString *dated = TGProfileLastSeenText(wasOnline);
			if (dated)
				text = dated;
			if (text) {
				weakSelf.headerStatusText = text;
				[weakSelf refreshScreen];
				return;
			}
			[TGSettingsService statusForUser:weakSelf.userId completion:^(NSString *status, TDError *error) {
				weakSelf.headerStatusText = error ? @"" : TGProfileText(status);
				[weakSelf refreshScreen];
			}];
		}];
		return;
	}
	if (!self.chatId)
		return;
	[TGContactsService groupOnlineSummaryForChat:self.chatId completion:^(NSString *text, NSInteger members, NSInteger online) {
		if (members > 0 && members != weakSelf.memberCount) {
			weakSelf.memberCount = members;
			[weakSelf rebuildManageRows];
		}
		NSString *summary = TGProfileText(text);
		if (summary) {
			weakSelf.headerStatusText = summary;
			[weakSelf refreshScreen];
			return;
		}
		[TGProfileService memberCountForChat:weakSelf.chatId completion:^(NSInteger count) {
			if (count > 0) {
				weakSelf.headerStatusText = TGStr_Conversation_StatusMembers(count);
				[weakSelf refreshScreen];
			}
		}];
	}];
}

- (void)statusPressed {
	NSString *hint = [self.statusInfo hiddenHint];
	if (!hint.length)
		return;
	[[[TGAlertView alloc] initWithTitle:nil message:hint delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)avatarPressed {
	if (!self.userId || self.profilePhotosLoaded)
		return;
	self.profilePhotosLoaded = YES;
	__weak typeof(self) weakSelf = self;
	[TGContactsService profilePhotosForUser:self.userId offset:0 limit:kOverlayPhotoLimit
								 completion:^(NSArray *photos, NSInteger total, TDError *error) {
									 [weakSelf adoptProfilePhotos:photos];
								 }];
}

- (void)adoptProfilePhotos:(NSArray *)photos {
	if (![photos isKindOfClass:[NSArray class]])
		return;
	NSMutableArray *usable = [NSMutableArray array];
	for (id entry in photos) {
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		id fileId = entry[@"fileId"];
		if ([fileId isKindOfClass:[NSNumber class]] && [fileId longLongValue] > 0)
			[usable addObject:[NSMutableDictionary dictionaryWithDictionary:@{@"fileId": fileId, @"needsDownload": @YES}]];
	}
	if (!usable.count)
		return;
	self.overlayPhotos = usable;
	[self refreshScreen];
}

- (void)photoPaged:(NSInteger)value {
	self.currentPhotoIndex = value;
}

- (void)photoRequested:(NSInteger)value {
	if (value < 0 || value >= (NSInteger)self.overlayPhotos.count)
		return;
	NSDictionary *photo = self.overlayPhotos[value];
	long long fileId = [photo[@"fileId"] longLongValue];
	if (fileId <= 0 || [self.overlayDownloads containsObject:@(fileId)])
		return;
	[self.overlayDownloads addObject:@(fileId)];
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.overlayDownloads removeObject:@(fileId)];
		if (!path.length)
			return;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *full = TGDecodeThumbnail(path, 640.0f);
			if (!full)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (value >= (NSInteger)weakSelf.overlayPhotos.count)
					return;
				NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:weakSelf.overlayPhotos[value]];
				model[@"image"] = full;
				model[@"needsDownload"] = @NO;
				weakSelf.overlayPhotos[value] = model;
				[weakSelf refreshScreen];
			});
		});
	}];
}

- (void)photoLongPressed:(NSInteger)value point:(CGPoint)point {
	NSInteger index = value;
	if (index < 0 || index >= (NSInteger)self.overlayPhotos.count)
		return;
	long long fileId = [self.overlayPhotos[index][@"fileId"] longLongValue];
	if (fileId <= 0)
		return;
	self.reportPhotoFileId = fileId;
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_PeerInfo_ReportProfilePhoto()
					  delegate:self
				   otherTitles:@[ TGStr_ReportPeer_ReasonSpam(),
						   TGStr_ReportPeer_ReasonViolence(),
						   TGStr_ReportPeer_ReasonPornography(),
						   TGStr_ReportPeer_ReasonChildAbuse(),
						   TGStr_ReportPeer_ReasonCopyright(),
						   TGStr_ReportPeer_ReasonUnrelatedLocation(),
						   TGStr_ReportPeer_ReasonFake(),
						   TGStr_ReportPeer_ReasonIllegalDrugs(),
						   TGStr_Passport_Identity_TypePersonalDetails(),
						   TGStr_ReportPeer_ReasonOther() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 100;
	UIView *host = self.navigationController.view ?: self.view;
	[sheet tg_showFromRect:CGRectMake(point.x, point.y, 1, 1) inView:host];
}

- (void)handleReportPhotoReasonSheetIndex:(NSInteger)index {
	NSArray *reasons = @[ @"spam", @"violence", @"pornography", @"childAbuse", @"copyright",
		@"unrelatedLocation", @"fake", @"illegalDrugs", @"personalDetails", @"custom" ];
	if (index < 0 || index >= (NSInteger)reasons.count) {
		self.reportPhotoFileId = 0;
		return;
	}
	self.reportPhotoReason = reasons[index];
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_Report_AdditionalDetailsText()
				 delegate:self
		cancelButtonTitle:nil
		otherButtonTitles:TGStr_PhotoEditor_Skip(), TGStr_MediaPicker_Send(), nil];
	alert.tag = 97;
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

- (void)handleReportPhotoAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	long long fileId = self.reportPhotoFileId;
	NSString *reason = self.reportPhotoReason;
	self.reportPhotoFileId = 0;
	self.reportPhotoReason = nil;
	if (fileId <= 0)
		return;
	NSString *text = buttonIndex == 1 ? [alertView textFieldAtIndex:0].text : nil;
	[self sendReportChatPhoto:fileId reason:reason text:text];
}

- (void)sendReportChatPhoto:(long long)fileId reason:(NSString *)reason text:(NSString *)text {
	__weak typeof(self) weakSelf = self;
	void (^send)(int64_t) = ^(int64_t targetChatId) {
		if (!targetChatId) {
			[weakSelf showToast:TGStr_Toast_CouldNotSendReport()];
			return;
		}
		[TGProfileService reportChatPhoto:targetChatId fileId:fileId reason:reason text:text
							   completion:^(BOOL ok) {
								   [weakSelf showToast:(ok
										   ? TGStr_Report_Succeed()
										   : TGStr_Toast_CouldNotSendReport())];
							   }];
	};
	if (self.chatId) {
		send(self.chatId);
		return;
	}
	if (!self.userId) {
		[self showToast:TGStr_Toast_CouldNotSendReport()];
		return;
	}
	[TGContactsService privateChatWithUser:self.userId completion:^(int64_t chatId, TDError *error) {
		send(chatId);
	}];
}

- (void)cancelOverlayDownloads {
	for (NSNumber *fileId in self.overlayDownloads) {
		if ([fileId longLongValue] > 0)
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}
	[self.overlayDownloads removeAllObjects];
}

#pragma mark actions

- (NSArray *)actionItems {
	NSMutableArray *items = [NSMutableArray array];
	if (self.userId) {
		[items addObject:@{@"title" : TGStr_UserInfo_SendMessage(), @"action" : @"message"}];
		if (self.contact)
			[items addObject:@{@"title" : TGStr_UserInfo_ShareContact(), @"action" : @"share"}];
		else
			[items addObject:@{@"title" : TGStr_UserInfo_AddContact(), @"action" : @"add"}];
		if (!self.isBot && self.canCall) {
			[items addObject:@{@"title" : TGStr_PeerInfo_ButtonCall(), @"action" : @"call", @"disabled" : @(self.blocked)}];
			if (self.canVideoCall)
				[items addObject:@{@"title" : TGStr_ContactList_Context_VideoCall(), @"action" : @"video", @"disabled" : @(self.blocked)}];
		}
	} else if (self.chatId) {
		if (self.canListMembers)
			[items addObject:@{@"title" : TGStr_GroupInfo_AddParticipant(), @"action" : @"addmember"}];
		[items addObject:@{@"title" : TGStr_Group_LeaveGroup(), @"action" : @"leave"}];
	}
	if (self.onSearchTapped && self.chatId)
		[items addObject:@{@"title" : TGStr_Conversation_ContextMenuSearchMessages(), @"action" : @"search"}];
	[items addObject:@{@"title" : TGStr_PeerInfo_ButtonMore(), @"action" : @"more"}];
	self.actionNames = items;
	return items;
}

- (void)performActionNamed:(NSString *)action anchor:(UIView *)anchor {
	[self anchorSheetToView:anchor];
	if ([action isEqualToString:@"story"]) {
		[self postStoryTapped];
		return;
	}
	if ([action isEqualToString:@"message"]) {
		[self openConversation];
		return;
	}
	if ([action isEqualToString:@"add"]) {
		[self runMoreAction:@"Add to contacts" anchor:anchor];
		return;
	}
	if ([action isEqualToString:@"share"]) {
		[self runMoreAction:@"Share contact" anchor:anchor];
		return;
	}
	if ([action isEqualToString:@"addmember"]) {
		if (self.navigationController)
			[self pushGroupMembersInto:self.navigationController adminsFirst:NO];
		return;
	}
	if ([action isEqualToString:@"leave"]) {
		[self confirmLeaveGroupFromView:anchor];
		return;
	}
	if ([action isEqualToString:@"call"] || [action isEqualToString:@"video"]) {
		if (!self.userId)
			return;
		if (self.blocked) {
			[self showToast:TGStr_Toast_CannotCallBlockedUser()];
			return;
		}
		[TGCallViewController presentForUserId:self.userId
										  name:self.name
										  outgoing:YES
										 video:[action isEqualToString:@"video"]];
	} else if ([action isEqualToString:@"search"]) {
		if (self.onSearchTapped)
			self.onSearchTapped();
	} else {
		[self showMoreMenuFrom:anchor];
	}
}

- (void)updateMuteButton {
	[self refreshScreen];
}

- (void)setNotificationsOn:(BOOL)on {
	if (!self.chatId)
		return;
	self.muted = !on;
	[TGProfileService setChat:self.chatId muted:self.muted];
}

- (void)openConversation {
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	NSString *name = TGProfileText(self.name);
	if (self.chatId) {
		for (UIViewController *controller in navigation.viewControllers) {
			if ([controller isKindOfClass:[TGChatViewController class]] && ((TGChatViewController *)controller).chatId == self.chatId) {
				[navigation popToViewController:controller animated:YES];
				return;
			}
		}
		TGChatViewController *chat = [[TGChatViewController alloc] init];
		chat.chatId = self.chatId;
		chat.chatTitle = name;
		[navigation pushViewController:chat animated:YES];
		return;
	}
	if (!self.userId)
		return;
	int64_t userId = self.userId;
	__weak typeof(self) weakSelf = self;
	void (^openChat)(NSInteger) = ^(NSInteger paidStarCount) {
		[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
			if (!chatId)
				return;
			TGChatViewController *chat = [[TGChatViewController alloc] init];
			chat.chatId = chatId;
			chat.chatTitle = name;
			chat.paidMessageStarCount = paidStarCount;
			[navigation pushViewController:chat animated:YES];
		}];
	};
	[TGProfileService canSendMessageToUser:userId completion:^(BOOL canSend, BOOL isPaid, NSInteger starCount, NSString *blockReason, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!canSend && ![blockReason isEqualToString:@"deleted"]) {
			NSString *restrictedName = name.length ? name : TGStr_Attachment_Contact();
			NSString *message = TGStr_Chat_ToastMessagingRestrictedToPremium_Text(restrictedName);
			TGAlertView *refused = [[TGAlertView alloc]
					initWithTitle:nil
						  message:message
						 delegate:nil
					cancelButtonTitle:TGStr_Common_OK()
					otherButtonTitles:nil];
			[refused show];
			return;
		}
		if (isPaid && starCount > 0) {
			NSString *contactName = strongSelf.name.length ? strongSelf.name : TGStr_Attachment_Contact();
			NSString *starsText = TGStr_Chat_PaidMessage_Confirm_Text_Stars(starCount);
			NSString *messagesText = TGStr_Chat_PaidMessage_Confirm_Text_Messages(1);
			NSString *message = TGStr_Chat_PaidMessage_Confirm_Single_Text(contactName, starsText, starsText, messagesText);
			NSString *payTitle = TGStr_Chat_PaidMessage_Confirm_PayForMessage(1);
			TGAlertView *confirm = [[TGAlertView alloc]
					initWithTitle:TGStr_Chat_PaidMessage_Confirm_Title()
						  message:message
				cancelButtonTitle:TGStr_Common_Cancel()
					okButtonTitle:payTitle
				  completionBlock:^(bool okButtonPressed) {
					  if (okButtonPressed)
						  openChat(starCount);
				  }];
			[confirm show];
			return;
		}
		openChat(0);
	}];
}

#pragma mark section metrics

- (BOOL)isFirstSection:(NSString *)kind {
	if (self.canPostStory)
		return [kind isEqualToString:@"story"];
	return [kind isEqualToString:@"details"];
}

- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails {
	BOOL group = [self isGroupProfile];
	BOOL secret = self.chatId != 0 && [TGContactsService isSecretChat:self.chatId];
	return (NSInteger)TGProfileSectionHeaderHeight(kind, first, group, secret, empty, hasDetails);
}

- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty {
	if (empty)
		return 0;
	if ([self isGroupProfile])
		return 1;
	if ([kind isEqualToString:@"details"])
		return 0;
	return 1 + ([UIScreen mainScreen].scale > 1.5f ? 0.5f : 1.0f);
}

- (NSInteger)storyHeader {
	return [self sectionHeaderHeightForKind:@"story" first:[self isFirstSection:@"story"] empty:NO hasDetails:self.details.count > 0];
}
- (double)storyFooter { return [self sectionFooterHeightForKind:@"story" empty:NO]; }
- (NSInteger)detailsHeader {
	return [self sectionHeaderHeightForKind:@"details" first:[self isFirstSection:@"details"] empty:(self.details.count == 0 && self.gifts.count == 0) hasDetails:self.details.count > 0];
}
- (double)detailsFooter { return [self sectionFooterHeightForKind:@"details" empty:(self.details.count == 0 && self.gifts.count == 0)]; }
- (NSInteger)actionsHeader {
	return [self sectionHeaderHeightForKind:@"actions" first:[self isFirstSection:@"actions"] empty:[self actionItems].count == 0 hasDetails:self.details.count > 0];
}
- (double)actionsFooter { return [self sectionFooterHeightForKind:@"actions" empty:[self actionItems].count == 0]; }
- (NSInteger)personalHeader {
	return [self sectionHeaderHeightForKind:@"personal" first:[self isFirstSection:@"personal"] empty:NO hasDetails:self.details.count > 0];
}
- (double)personalFooter { return [self sectionFooterHeightForKind:@"personal" empty:NO]; }
- (NSInteger)manageHeader {
	return [self sectionHeaderHeightForKind:@"manage" first:[self isFirstSection:@"manage"] empty:self.manageRows.count == 0 hasDetails:self.details.count > 0];
}
- (double)manageFooter { return [self sectionFooterHeightForKind:@"manage" empty:self.manageRows.count == 0]; }
- (NSInteger)membersHeader {
	return [self sectionHeaderHeightForKind:@"members" first:[self isFirstSection:@"members"] empty:self.members.count == 0 hasDetails:self.details.count > 0];
}
- (double)membersFooter { return [self sectionFooterHeightForKind:@"members" empty:self.members.count == 0]; }
- (NSInteger)mediaHeader {
	return [self sectionHeaderHeightForKind:@"media" first:[self isFirstSection:@"media"] empty:NO hasDetails:self.details.count > 0];
}
- (double)mediaFooter { return [self sectionFooterHeightForKind:@"media" empty:NO]; }
- (NSInteger)deleteHeader {
	return [self sectionHeaderHeightForKind:@"delete" first:[self isFirstSection:@"delete"] empty:NO hasDetails:self.details.count > 0];
}
- (double)deleteFooter { return [self sectionFooterHeightForKind:@"delete" empty:NO]; }

#pragma mark actions

- (void)selectDetailsModel:(NSDictionary *)model {
	[self anchorSheetToRowWithIdentifier:[NSString stringWithFormat:@"details_%@", model[@"key"]]];
	NSString *label = model[@"key"];
	if ([label hasPrefix:@"detail-"])
		label = [label substringFromIndex:[@"detail-" length]];
	if ([label isEqualToString:@"note"]) {
		[self editNote];
		return;
	}
	if ([label isEqualToString:@"about"]) {
		[self openBioEntityIfAny];
		return;
	}
	if ([label isEqualToString:@"groups in common"]) {
		[self openCommonGroups];
		return;
	}
	if ([label isEqualToString:@"invite link"]) {
		[self showInviteLinkActions];
		return;
	}
	if ([label isEqualToString:@"username"]) {
		if (self.usernameIsCollectible) {
			[self showCollectibleInfoForUsername:self.collectibleUsername];
			return;
		}
		[self showUsernameCode:model[@"detail"]];
		return;
	}
	if ([label isEqualToString:@"mobile"]) {
		[self dialPhoneNumber];
		return;
	}
	if ([label isEqualToString:@"song"]) {
		[self toggleSongPlayback];
		return;
	}
}

- (void)selectManageModel:(NSDictionary *)model {
	[self anchorSheetToRowWithIdentifier:[NSString stringWithFormat:@"manage_%@", model[@"key"]]];
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	[self openManageAction:action];
}

- (void)setManageModel:(NSDictionary *)model on:(BOOL)on {
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	if ([action isEqualToString:@"viewastopics"])
		[self applyViewAsTopics:on];
}

- (void)selectMembersModel:(NSDictionary *)model {
	NSNumber *userId = model[@"userId"];
	if (![userId isKindOfClass:[NSNumber class]] || [userId longLongValue] == 0)
		return;
	for (id member in self.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		if (TGProfileInt64(member[@"id"]) == [userId longLongValue]) {
			[self openMember:member];
			return;
		}
	}
}

- (void)openPersonal {
	[self openChatId:self.personalChatId title:self.personalChatTitle];
}

- (void)sharedMediaTapped {
	[self openSharedMedia];
}

- (void)notificationsChanged:(BOOL)value {
	[self setNotificationsOn:value];
}

- (void)deleteContact {
	[self anchorSheetToRowWithIdentifier:@"delete"];
	[self deleteContactTapped];
}

@end
