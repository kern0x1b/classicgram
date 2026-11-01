#import <UIKit/UIKit.h>
#import "UGSegmentedMetrics.h"

@interface UGSegmentedSwitch : UIControl

- (instancetype)initWithStyle:(UGSegmentedStyle)style divided:(BOOL)divided;

@property (nonatomic, assign, readonly) UGSegmentedStyle style;
@property (nonatomic, assign, readonly) BOOL divided;
@property (nonatomic, copy) NSArray *titles;
@property (nonatomic, assign) NSInteger selectedSegmentIndex;
@property (nonatomic, assign) CGFloat inset;
@property (nonatomic, assign) BOOL firesOnTouchDown;

@end
