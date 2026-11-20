#import "TGTableScreenController.h"
#import "TGChatFolderLinkPreviewBridge.h"

@interface TGChatFolderLinkPreviewController : TGTableScreenController

@property (nonatomic, weak) id<TGChatFolderLinkPreviewBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatFolderLinkPreviewBridge>)bridge;

@end
