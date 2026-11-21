#import "TGStickersController.h"
#import "TGStickersListBridge.h"

@class TDStickerSet;
@class TDStickerSetInfo;

typedef NS_ENUM(NSInteger, TGStickersPage) {
	TGStickersPageRoot = 0,
	TGStickersPageTrending = 1,
	TGStickersPageArchived = 2,
	TGStickersPageFavourites = 3,
	TGStickersPageSet = 4
};

@interface TGStickersViewController : TGStickersController <TGStickersListHandler>

@property (nonatomic, assign, readonly) TGStickersPage page;

@property (nonatomic, assign) int64_t setId;

@property (nonatomic, strong) TDStickerSetInfo *setInfo;

@property (nonatomic, strong) TDStickerSet *set;

- (instancetype)initWithPage:(TGStickersPage)page;
- (instancetype)init NS_UNAVAILABLE;

@end
