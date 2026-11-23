#import "TGTableScreenController.h"
#import "TGStoryMessagePickerBridge.h"

@interface TGStoryMessagePickerController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryMessagePickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryMessagePickerBridge>)bridge;

@end
