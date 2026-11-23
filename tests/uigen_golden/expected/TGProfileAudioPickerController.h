#import "TGTableScreenController.h"
#import "TGProfileAudioPickerBridge.h"

@interface TGProfileAudioPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGProfileAudioPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProfileAudioPickerBridge>)bridge;

@end
