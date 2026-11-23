#import "TGTableScreenController.h"
#import "TGEmojiStatusPickerBridge.h"

@interface TGEmojiStatusPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGEmojiStatusPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGEmojiStatusPickerBridge>)bridge;

@end
