#import "TGStickerSuggestMode.h"
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGStrings.h"

TGStickerSuggestMode TGStickersSuggestMode(void) {
	NSError *error = nil;
	NSInteger mode = [TGPreferences stickersSuggestModeWithError:&error];
	if (!error)
		return (TGStickerSuggestMode)mode;
	if ([TGPreferences resetStickersSuggestModeAfterFault:error])
		[TGPreferenceFaultNotice reportResetOfSetting:TGStr_Stickers_SuggestStickers()];
	return (TGStickerSuggestMode)[TGPreferences stickersSuggestModeWithError:NULL];
}
