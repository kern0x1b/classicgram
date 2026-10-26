#import "TGWallpaperListText.h"
#import "TGListStateText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGWallpaperListText(BOOL loaded, BOOL failed) {
	return TGListStateText(loaded, failed,
		TGStr_Channel_NotificationLoading(),
		TGStr_Wallpaper_ListLoadFailed(),
		TGStr_Wallpaper_ListEmpty());
}
