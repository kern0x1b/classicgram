#import "TGTableScreenController.h"
#import "TGPhoneLabelBridge.h"

@interface TGPhoneLabelController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGPhoneLabelItem> item);

@property (nonatomic, weak) id<TGPhoneLabelBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPhoneLabelBridge>)bridge;

@end
