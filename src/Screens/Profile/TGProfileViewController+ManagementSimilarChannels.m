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
#import "TGProfileViewController+ManagementSimilarChannels.h"

@implementation TGProfileViewController (ManagementSimilarChannels)

- (void)showSimilarChannels {
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService similarChatsForChat:self.chatId completion:^(NSArray<TDChat *> *chats, NSInteger total, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showToast:TGStr_Toast_SimilarChannelsLoadFailed()];
			return;
		}
		if (!chats.count) {
			[strongSelf showToast:TGStr_Toast_NoSimilarChannelsFound()];
			return;
		}
		NSInteger shown = MIN((NSUInteger)8, chats.count);
		TGSimilarChannelsController *list = [[TGSimilarChannelsController alloc]
				initWithBridge:[[TGSimilarChannelsScreenBridge alloc] initWithChats:[chats subarrayWithRange:NSMakeRange(0, shown)]
																			   total:MAX(total, (NSInteger)chats.count)]];
		list.onPick = ^(id<TGSimilarChannelsItem> chat) {
			[weakSelf openSimilarChannelId:chat.chatId title:chat.title];
		};
		[strongSelf.navigationController pushViewController:list animated:YES];
	}];
}

- (void)openSimilarChannelId:(int64_t)targetId title:(NSString *)title {
	if (!targetId)
		return;
	[[TGClient shared] send:[[TDOpenChatSimilarChat alloc] initWithChatId:self.chatId openedChatId:targetId]];
	[self openChatId:targetId title:title];
}

@end
