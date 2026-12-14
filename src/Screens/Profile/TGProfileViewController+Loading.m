#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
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
#import "TGLazyFramework.h"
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
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (Loading)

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

- (void)loadProfileExtras {
	if (self.userId) {
		[self loadUserProfileExtras];
		return;
	}
	if (!self.chatId)
		return;
	[self loadChatProfileExtras];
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

@end
