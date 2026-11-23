#import "TGTableScreenController.h"
#import "TGSavedMessagesBridge.h"

@interface TGSavedMessagesController : TGTableScreenController

@property (nonatomic, weak) id<TGSavedMessagesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSavedMessagesBridge>)bridge;

@end
