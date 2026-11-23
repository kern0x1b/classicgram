#import "TGTableScreenController.h"
#import "TGSavedMessagesTagsBridge.h"

@interface TGSavedMessagesTagsController : TGTableScreenController

@property (nonatomic, weak) id<TGSavedMessagesTagsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSavedMessagesTagsBridge>)bridge;

@end
