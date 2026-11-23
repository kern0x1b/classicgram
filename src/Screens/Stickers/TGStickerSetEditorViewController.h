#import "TGStickerSetEditorController.h"

@class TDStickerSet;
@class TDStickerSetInfo;

@interface TGStickerSetEditorViewController : TGStickerSetEditorController

@property (nonatomic, assign) int64_t userId;

@property (nonatomic, strong) TDStickerSetInfo *setInfo;

@property (nonatomic, strong) TDStickerSet *set;

@end
