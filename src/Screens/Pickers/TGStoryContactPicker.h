#import "TGStoryContactPickerController.h"

@interface TGStoryContactPicker : TGStoryContactPickerController
@property (nonatomic, copy) void (^onPicked)(NSArray *userIds);
@property (nonatomic, copy) NSArray *preselected;
+ (void)presentFrom:(UIViewController *)host
		 anchorRect:(CGRect)anchorRect
		 anchorView:(UIView *)anchorView
			  title:(NSString *)title
		preselected:(NSArray *)preselected
			 picked:(void (^)(NSArray *userIds))picked;
@end
