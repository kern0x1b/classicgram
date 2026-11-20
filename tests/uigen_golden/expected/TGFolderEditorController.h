#import "TGTableScreenController.h"
#import "TGFolderEditorBridge.h"

@interface TGFolderEditorController : TGTableScreenController

@property (nonatomic, weak) id<TGFolderEditorBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFolderEditorBridge>)bridge;

@end
