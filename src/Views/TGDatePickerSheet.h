#import <UIKit/UIKit.h>

typedef enum {
	TGDatePickerSheetActionCancel = 0,
	TGDatePickerSheetActionDone = 1,
	TGDatePickerSheetActionOther = 2
} TGDatePickerSheetAction;

@class TGDatePickerSheet;

typedef void (^TGDatePickerSheetCompletion)(TGDatePickerSheet *sheet, TGDatePickerSheetAction action);

@interface TGDatePickerSheet : NSObject

- (instancetype)initWithDatePickerMode:(UIDatePickerMode)datePickerMode;

@property (nonatomic, assign, readonly) UIDatePickerMode datePickerMode;
@property (nonatomic, strong) NSDate *date;
@property (nonatomic, strong) NSDate *minimumDate;
@property (nonatomic, strong) NSDate *maximumDate;
@property (nonatomic, assign) NSInteger minuteInterval;
@property (nonatomic, assign) NSTimeInterval countDownDuration;

@property (nonatomic, copy) NSString *doneTitle;
@property (nonatomic, copy) NSString *otherTitle;

@property (nonatomic, copy) NSString *switchTitle;
@property (nonatomic, assign) BOOL switchOn;

@property (nonatomic, copy) void (^dateChanged)(TGDatePickerSheet *sheet);
@property (nonatomic, copy) TGDatePickerSheetCompletion completion;

- (void)showFromRect:(CGRect)rect inView:(UIView *)view;
- (void)showFromBarButtonItem:(UIBarButtonItem *)item inView:(UIView *)view;

@end
