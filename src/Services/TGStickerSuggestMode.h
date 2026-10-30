#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGStickerSuggestMode) {
	TGStickerSuggestModeAll = 0,
	TGStickerSuggestModeInstalled = 1,
	TGStickerSuggestModeNone = 2
};

TGStickerSuggestMode TGStickersSuggestMode(void);
