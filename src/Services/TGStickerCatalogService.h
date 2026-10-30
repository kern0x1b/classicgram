#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGStickerSuggestMode) {
	TGStickerSuggestModeAll = 0,
	TGStickerSuggestModeInstalled = 1,
	TGStickerSuggestModeNone = 2
};

extern NSString *const TGStickerSuggestModeKey;

TGStickerSuggestMode TGStickersSuggestMode(void);

@interface TGStickerCatalogService : NSObject
@end

#import "TGStickerCatalogService+Facade.h"
