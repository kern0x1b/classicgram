#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGProfileHeaderData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, strong) UIView *view;

+ (instancetype)dataWithView:(UIView *)view;

@end
