#import <UIKit/UIKit.h>

typedef void (^TGImagePresenterCompletion)(NSDictionary *info);

@interface TGImagePresenter : NSObject

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
			   anchorRect:(CGRect)anchorRect
				   inView:(UIView *)view
			   completion:(TGImagePresenterCompletion)completion;

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
			   anchorRect:(CGRect)anchorRect
				   inView:(UIView *)view
				configure:(void (^)(UIImagePickerController *picker))configure
			   completion:(TGImagePresenterCompletion)completion;

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
			barButtonItem:(UIBarButtonItem *)barButtonItem
			   completion:(TGImagePresenterCompletion)completion;

+ (void)presentActivityItems:(NSArray *)items
						from:(UIViewController *)presenter
				  anchorRect:(CGRect)anchorRect
					  inView:(UIView *)view;

+ (void)presentActivityItems:(NSArray *)items
						from:(UIViewController *)presenter
			   barButtonItem:(UIBarButtonItem *)barButtonItem;

@end
