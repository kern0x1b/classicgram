#import "TGAppCacheCoordinator.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGRemoteImageView.h"
#import "TGSettingsDefaults.h"
#import "TGStarsViewController.h"
#import "TGStickerPanelView.h"
#import "TGStickerThumbnailCache.h"
#import "TGGifPickerViewController.h"
#import "TGMusicPlayer.h"
#import "TGTheme.h"
#import "TGAudioMetadata.h"
#import "TGAppSettingsBackground.h"
#import "TGStoryComposer.h"

extern void TGResetActiveChatThemeCachesForAccountSwitch(void);

static NSMutableArray *TGAppCacheObservers;

void TGInstallAppCacheCoordinator(void) {
	if (TGAppCacheObservers)
		return;
	TGAppCacheObservers = [NSMutableArray array];
	[TGAppCacheObservers addObject:[TGAccountCachesWillReset observe:^{
		[TGRemoteImageView tgPurgeMemoryCache];
		[TGStarsViewController resetPaidMediaUnlocksForAccountSwitch];
		TGSettingsResetAutoDownloadPresetCacheForAccountSwitch();
		TGSettingsResetDataSaverCacheForAccountSwitch();
		[TGStickerPanelView resetSectionSnapshotForAccountSwitch];
		[TGStickerThumbnailCache purgeMemory];
		[TGGifPickerViewController purgeVideoStillCacheForAccountSwitch];
		[TGMusicPlayer resetForAccountSwitch];
		[TGTheme resetDefaultBackgroundIdForAccountSwitch];
		[TGAudioMetadata flush];
		TGResetActiveChatThemeCachesForAccountSwitch();
	}]];
	[TGAppCacheObservers addObject:[TGStoryComposerCancelAllRequested observe:^{
		[TGStoryComposer cancelAllForAccountSwitch];
	}]];
	[TGAppCacheObservers addObject:[TGRemoteImageMemoryPurgeRequested observe:^{
		[TGRemoteImageView tgPurgeMemoryCache];
	}]];
	[TGAppCacheObservers addObject:[TGDefaultBackgroundDidChange observe:^(TGDefaultBackgroundDidChangePayload *payload) {
		BOOL isPhoto = payload.background.type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper;
		[TGTheme shared].defaultBackgroundId = isPhoto ? TGASBackgroundIdentifier(payload.background) : nil;
	}]];
}
