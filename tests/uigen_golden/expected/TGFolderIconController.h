#import "TGTableScreenController.h"
#import "TGFolderIconBridge.h"

@interface TGFolderIconController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGFolderIconItem> item);

@property (nonatomic, weak) id<TGFolderIconBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFolderIconBridge>)bridge;

@end
