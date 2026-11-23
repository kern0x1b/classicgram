#import "TGTableScreenController.h"
#import "TGChatIdPickerBridge.h"

@interface TGChatIdPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGChatIdPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatIdPickerBridge>)bridge;

@end
