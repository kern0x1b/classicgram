#import "TGStickerSetEditorScreenController.h"

@class TDStickerSet;
@class TDStickerSetInfo;

@interface TGStickerSetEditorViewController : TGStickerSetEditorScreenController

@property (nonatomic, assign) int64_t userId;

@property (nonatomic, strong) TDStickerSetInfo *setInfo;

@property (nonatomic, strong) TDStickerSet *set;

@end
