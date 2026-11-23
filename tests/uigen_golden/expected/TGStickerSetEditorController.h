#import "TGTableScreenController.h"
#import "TGStickerSetEditorBridge.h"

@interface TGStickerSetEditorController : TGTableScreenController

@property (nonatomic, weak) id<TGStickerSetEditorBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStickerSetEditorBridge>)bridge;

@end
