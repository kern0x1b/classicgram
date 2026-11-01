#import "TGTableScreenController.h"
#import "TGFolderIconBridge.h"

@interface TGFolderIconController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGFolderIconItem> item);

- (instancetype)initWithBridge:(id<TGFolderIconBridge>)bridge;

@end
