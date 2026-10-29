#import "TGTableScreenController.h"

@class TDStickerSet;
@class TDStickerSetInfo;

@interface TGStickerSetEditorViewController : TGTableScreenController

@property (nonatomic, assign) int64_t userId;

@property (nonatomic, strong) TDStickerSetInfo *setInfo;

@property (nonatomic, strong) TDStickerSet *set;

@end
