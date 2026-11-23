#import "TGStarsViewController.h"
#import "TGFriendlyError.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGClient+ChatList.h"
#import "TGStarGiftService.h"
#import "TDLib.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGChatService.h"
@implementation TGStarsViewController (ChannelGifts)

- (void)pushGiftsOfChat:(int64_t)chatId {
	NSString *chatTitle = [TGChatService cachedTitleForChatId:chatId];
	TGStarsListViewController *list = [[TGStarsListViewController alloc]
		initWithTitle:chatTitle.length ? chatTitle : TGStr_PeerInfo_PaneGifts()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_ChannelGifts_NoGifts();
	list.comment = TGStr_Stars_ChannelGifts_NotificationsReachEveryAdmin();
	[self.navigationController pushViewController:list animated:YES];
	[self loadChannelGiftsPage:@"" chatId:chatId list:list];
}

- (NSDictionary *)notifyToggleRowForChat:(int64_t)chatId
									 list:(TGStarsListViewController *)list
								  enabled:(BOOL)enabled {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	return TGStarsRow(TGStr_PeerInfo_Gifts_ChannelNotify(), nil,
		enabled ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff(),
		^{
			typeof(self) innerSelf = weakSelf;
			TGStarsListViewController *innerList = weakList;
			if (!innerSelf || !innerList)
				return;
			BOOL newValue = !enabled;
			[TGStarGiftService setGiftNotificationsWithChatId:chatId areEnabled:newValue completion:^(__unused TDOk *result, TDError *error) {
				typeof(self) doneSelf = weakSelf;
				TGStarsListViewController *doneList = weakList;
				if (!doneSelf)
					return;
				if (error != nil) {
					[doneSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Stars_ChannelGifts_NotifySettingFailed())];
					return;
				}
				[doneSelf showMessage:newValue
					? TGStr_PeerInfo_Gifts_ChannelNotifyTooltip()
					: TGStr_PeerInfo_Gifts_ChannelNotifyDisabledTooltip()];
				if (doneList && doneList.rows.count) {
					doneList.rows[doneList.rows.count - 1] =
						[doneSelf notifyToggleRowForChat:chatId list:doneList enabled:newValue];
					[doneList.tableView reloadData];
				}
			}];
		});
}

- (void)loadChannelGiftsPage:(NSString *)offset chatId:(int64_t)chatId
						list:(TGStarsListViewController *)list {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[TGStarGiftService receivedGiftsForChatWithId:chatId
										   offset:offset
											limit:(int32_t)kStarsGiftPageSize
									   completion:^(TDReceivedGifts *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		if (error != nil) {
			[strongList finishLoadingWithMore:NO];
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		for (TDReceivedGift *gift in result.gifts) {
			TDUpgradedGift *unique = TGStarsReceivedUpgradedGift(gift);
			NSString *title = unique.title.length ? unique.title : TGStr_Gift_View_Title();
			NSString *sender = [strongSelf senderNameForGift:gift];
			NSString *subtitle = sender.length ? TGStr_Stars_ChannelGifts_FromSender(sender) : TGStr_Stars_ChannelGifts_FromAnonymous();
			void (^openGift)(void) = ^{
				typeof(self) innerSelf = weakSelf;
				if (innerSelf)
					[innerSelf pushGiftDetails:gift channelGift:YES];
			};
			[strongList appendRow:TGStarsRow(title, subtitle, nil, openGift)];
		}
		NSString *next = result.nextOffset;
		if (next.length) {
			strongList.loadMoreBlock = ^{
				typeof(self) innerSelf = weakSelf;
				TGStarsListViewController *innerList = weakList;
				if (innerSelf && innerList)
					[innerSelf loadChannelGiftsPage:next chatId:chatId list:innerList];
			};
			[strongList finishLoadingWithMore:YES];
			return;
		}
		[strongList finishLoadingWithMore:NO];
		[strongList appendRow:[strongSelf notifyToggleRowForChat:chatId list:strongList enabled:result.areNotificationsEnabled]];
		[strongList.tableView reloadData];
	}];
}

- (void)pushChannelGifts {
	__weak typeof(self) weakSelf = self;
	[self pickChatWithHandler:^(int64_t chatId) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushGiftsOfChat:chatId];
	}];
}

@end
