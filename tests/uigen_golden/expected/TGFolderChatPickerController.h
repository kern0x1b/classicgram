#import "TGTableScreenController.h"
#import "TGFolderChatPickerBridge.h"

@interface TGFolderChatPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGFolderChatPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFolderChatPickerBridge>)bridge;

@end
