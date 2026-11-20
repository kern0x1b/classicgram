#import "TGTableScreenController.h"
#import "TGStoryContactPickerBridge.h"

@interface TGStoryContactPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryContactPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryContactPickerBridge>)bridge;

@end
