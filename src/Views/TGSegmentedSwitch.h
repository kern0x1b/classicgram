#import <UIKit/UIKit.h>
#import "TGSegmentedMetrics.h"

@interface TGSegmentedSwitch : UIControl

- (instancetype)initWithStyle:(TGSegmentedStyle)style divided:(BOOL)divided;

@property (nonatomic, assign, readonly) TGSegmentedStyle style;
@property (nonatomic, assign, readonly) BOOL divided;
@property (nonatomic, copy) NSArray *titles;
@property (nonatomic, assign) NSInteger selectedSegmentIndex;
@property (nonatomic, assign) CGFloat inset;
@property (nonatomic, assign) BOOL firesOnTouchDown;

@end
