#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableHostedViewData : NSObject <TGTableSlotData>

@property (nonatomic, strong) UIView *hostedView;
@property (nonatomic, assign) CGFloat height;

+ (instancetype)dataWithView:(UIView *)view height:(CGFloat)height;

@end
