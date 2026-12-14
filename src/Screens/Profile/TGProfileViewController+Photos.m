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

@implementation TGProfileViewController (Photos)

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
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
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

@end
