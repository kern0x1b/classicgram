#import "TGTableScreenController.h"
#import "TGSavedMessagesTagFilterBridge.h"

@interface TGSavedMessagesTagFilterController : TGTableScreenController

@property (nonatomic, weak) id<TGSavedMessagesTagFilterBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSavedMessagesTagFilterBridge>)bridge;

@end
