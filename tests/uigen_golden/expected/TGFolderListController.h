#import "TGTableScreenController.h"
#import "TGFolderListBridge.h"

@interface TGFolderListController : TGTableScreenController

@property (nonatomic, weak) id<TGFolderListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFolderListBridge>)bridge;

@end
