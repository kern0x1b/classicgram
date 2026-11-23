#import "TGTableScreenController.h"
#import "TGProfileAudioBridge.h"

@interface TGProfileAudioController : TGTableScreenController

@property (nonatomic, weak) id<TGProfileAudioBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProfileAudioBridge>)bridge;

@end
