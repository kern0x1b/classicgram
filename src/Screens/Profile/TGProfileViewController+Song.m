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

@implementation TGProfileViewController (Song)

- (BOOL)isSongPlaying {
	return self.songPlayer.playing && self.songPlayerFileId == self.profileAudioInfo.audio.identifier;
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
		AVAudioPlayer *player = [[TGAVClass(AVAudioPlayer) alloc]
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

@end
