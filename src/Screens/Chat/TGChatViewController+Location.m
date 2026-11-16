#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+MessageContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGMessageService.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"

@implementation TGChatViewController (Location)

- (void)showLocationOptions {
	BOOL liveActive = self.liveLocationMessageId != 0;
	NSMutableArray *otherTitles = [NSMutableArray array];
	if (!liveActive)
		[otherTitles addObject:TGStr_Map_SendMyCurrentLocation()];
	if (liveActive)
		[otherTitles addObject:TGStr_Conversation_StopLiveLocation()];
	else
		[otherTitles addObject:TGStr_Map_ShareLiveLocation()];
	if (!liveActive)
		[otherTitles addObject:TGStr_Map_SendThisPlace()];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Attachment_Location()
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kLocationSheetTag;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)runLocationOption:(NSString *)chosen {
	if ([chosen isEqualToString:TGStr_Map_SendMyCurrentLocation()]) {
		self.locationMode = @"point";
		[self sendCurrentLocation];
		return;
	}
	if ([chosen isEqualToString:TGStr_Map_ShareLiveLocation()]) {
		self.locationMode = @"live";
		[self sendCurrentLocation];
		return;
	}
	if ([chosen isEqualToString:TGStr_Conversation_StopLiveLocation()]) {
		[self stopSharingLiveLocation];
		return;
	}
	if ([chosen isEqualToString:TGStr_Map_SendThisPlace()]) {
		[self prefetchVenueLocation];
		UIAlertView *ask =
			[[TGAlertView alloc] initWithTitle:TGStr_Chat_Place()
									   message:TGStr_Chat_ItsName()
									  delegate:self
							 cancelButtonTitle:TGStr_Common_Cancel()
							 otherButtonTitles:TGStr_Common_Next(), nil];
		if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
			ask.alertViewStyle = UIAlertViewStylePlainTextInput;
		ask.tag = kVenueTitleAlertTag;
		[ask show];
	}
}

- (void)stopSharingLiveLocation {
	if (!self.liveLocationMessageId)
		return;
	int64_t messageId = self.liveLocationMessageId;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService stopLiveLocationWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Map_StopLiveLocationFailed()
							seconds:3
						   onCommit:nil];
			return;
		}
		if (strongSelf.liveLocationMessageId == messageId) {
			strongSelf.liveLocationMessageId = 0;
			strongSelf.locationMode = nil;
			[strongSelf stopLiveLocationTrackingCleanup];
			[strongSelf refreshLiveLocationTimerState];
		}
		[strongSelf reload];
	}];
}
@end
