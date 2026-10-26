#import "TGStickerSearchFooter.h"

#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGStickerSearchFooterText(BOOL failed, NSUInteger setCount) {
	if (setCount)
		return nil;
	if (failed)
		return TGStr_Stickers_SearchFailed();
	return TGStr_Stickers_NoStickersFound();
}
