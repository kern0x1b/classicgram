#import "TGTableScreenController.h"
#import "TGPhoneLabelBridge.h"

@interface TGPhoneLabelController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGPhoneLabelItem> item);

- (instancetype)initWithBridge:(id<TGPhoneLabelBridge>)bridge;

@end
