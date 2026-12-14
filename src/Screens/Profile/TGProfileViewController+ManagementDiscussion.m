#import "TDError.h"
#import "TDLib.h"
#import "TGProfileViewController.h"
#import "TGFriendlyError.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSimilarChannelsController.h"
#import "TGSimilarChannelsScreenBridge.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGChatViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TDLib.h"
#import "TGChatManagementDerivation.h"
#import "TGGroupInfo.h"
#import "TGPremiumService.h"
#import "TGProfileViewController+ManagementDiscussion.h"

@implementation TGProfileViewController (ManagementDiscussion)

- (void)openDiscussionGroup {
	if (self.discussionChatId) {
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_VoiceChat_DiscussionGroup()
						  delegate:self
					   otherTitles:@[ TGStr_Conversation_LinkDialogOpen(),
						   TGStr_Channel_DiscussionGroup_UnlinkGroup() ]
				  destructiveIndex:-1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 76;
		[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGProfileService suitableDiscussionChatsWithCompletion:^(NSArray *chats, TDError *error) {
		if (error) {
			[weakSelf showToast:TGStr_Login_UnknownError()];
			return;
		}
		NSMutableArray *usable = [NSMutableArray array];
		if (![chats isKindOfClass:[NSArray class]])
			chats = @[];
		for (id chat in chats) {
			if (![chat isKindOfClass:[NSDictionary class]])
				continue;
			if (TGProfileInt64(chat[@"id"]))
				[usable addObject:chat];
		}
		if (!usable.count) {
			[weakSelf showToast:TGStr_Toast_NoGroupToLink()];
			return;
		}
		weakSelf.discussionCandidates = usable;
		NSMutableArray *titles = [NSMutableArray array];
		for (NSDictionary *chat in usable) {
			NSString *title = TGProfileText(chat[@"title"]) ?: TGStr_Conversation_InfoGroup();
			NSString *suffix = [weakSelf discussionCandidateIneligibilitySuffix:[chat[@"ineligibility"] integerValue]];
			if (suffix.length)
				title = [NSString stringWithFormat:@"%@ (%@)", title, suffix];
			[titles addObject:title];
		}
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_Channel_DiscussionGroup_LinkGroup()
						  delegate:weakSelf
					   otherTitles:titles
				  destructiveIndex:-1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 75;
		[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(weakSelf.view.bounds), CGRectGetMidY(weakSelf.view.bounds), 1, 1) inView:weakSelf.view];
	}];
}

- (void)linkDiscussionChat:(int64_t)discussionChatId {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setDiscussionGroup:discussionChatId forChannel:self.chatId changed:^{
		weakSelf.discussionChatId = discussionChatId;
		weakSelf.discussionTitle = nil;
		[weakSelf rebuildManageRows];
	} title:^(int64_t chatId, NSString *title, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.discussionTitle = TGProfileText(title);
		[strongSelf rebuildManageRows];
	} finished:^(TDError *error) {
		NSString *changed = discussionChatId ? TGStr_Toast_DiscussionGroupLinked() : TGStr_Toast_DiscussionGroupRemoved();
		NSString *failure = TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotChangeDiscussionGroup());
		[weakSelf showToast:(!error ? changed : failure)];
	}];
}

- (NSString *)discussionCandidateIneligibilitySuffix:(TGDiscussionIneligibility)ineligibility {
	switch (ineligibility) {
		case TGDiscussionIneligibilityNone:
			return nil;
		case TGDiscussionIneligibilityNeedsUpgrade:
			return TGStr_Channel_DiscussionGroup_NeedsUpgradeSuffix();
		case TGDiscussionIneligibilityNeedsHistoryToggle:
			return TGStr_Channel_DiscussionGroup_NeedsHistorySuffix();
	}
	return nil;
}

- (NSString *)discussionCandidateIneligibilityToast:(TGDiscussionIneligibility)ineligibility {
	switch (ineligibility) {
		case TGDiscussionIneligibilityNone:
			return TGStr_Toast_CouldNotChangeDiscussionGroup();
		case TGDiscussionIneligibilityNeedsUpgrade:
			return TGStr_Toast_DiscussionGroupNeedsUpgrade();
		case TGDiscussionIneligibilityNeedsHistoryToggle:
			return TGStr_Toast_DiscussionGroupNeedsHistoryEnabled();
	}
	return TGStr_Toast_CouldNotChangeDiscussionGroup();
}

@end
