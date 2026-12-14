#import "TGImagePresenter.h"
#import <objc/runtime.h>

static char TGImagePresenterSessionKey;

@interface TGImagePresenterSession : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIPopoverControllerDelegate>

@property (nonatomic, strong) UIViewController *content;
@property (nonatomic, strong) UIPopoverController *popover;
@property (nonatomic, copy) TGImagePresenterCompletion completion;

@end

@implementation TGImagePresenterSession

- (void)finishWithInfo:(NSDictionary *)info dismissPopover:(BOOL)dismissPopover {
	TGImagePresenterCompletion completion = self.completion;
	UIPopoverController *popover = self.popover;
	UIViewController *content = self.content;
	self.completion = nil;
	self.popover = nil;
	self.content = nil;
	if (dismissPopover && popover != nil) {
		[popover dismissPopoverAnimated:YES];
		if (completion != nil)
			completion(info);
	} else if (dismissPopover) {
		[content dismissViewControllerAnimated:YES completion:^{
			if (completion != nil)
				completion(info);
		}];
	} else if (completion != nil) {
		completion(info);
	}
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
	[self finishWithInfo:info dismissPopover:YES];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[self finishWithInfo:nil dismissPopover:YES];
}

- (void)popoverControllerDidDismissPopover:(UIPopoverController *)popoverController {
	[self finishWithInfo:nil dismissPopover:NO];
}

@end

static void TGImagePresenterShowPicker(UIViewController *presenter, UIImagePickerControllerSourceType sourceType, NSArray *mediaTypes, BOOL allowsEditing, CGRect anchorRect, UIView *view, UIBarButtonItem *barButtonItem, void (^configure)(UIImagePickerController *picker), TGImagePresenterCompletion completion)
{
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = sourceType;
	if (mediaTypes.count)
		picker.mediaTypes = mediaTypes;
	picker.allowsEditing = allowsEditing;
	if (configure != nil)
		configure(picker);

	TGImagePresenterSession *session = [[TGImagePresenterSession alloc] init];
	session.content = picker;
	session.completion = completion;
	picker.delegate = session;
	objc_setAssociatedObject(picker, &TGImagePresenterSessionKey, session, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad && sourceType != UIImagePickerControllerSourceTypeCamera) {
		UIPopoverController *popover = [[UIPopoverController alloc] initWithContentViewController:picker];
		popover.delegate = session;
		session.popover = popover;
		if (barButtonItem != nil)
			[popover presentPopoverFromBarButtonItem:barButtonItem permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
		else {
			NSCAssert(view != nil && !CGRectIsEmpty(anchorRect), @"an iPad photo library popover needs the rect of the control it opens from");
			[popover presentPopoverFromRect:anchorRect inView:view permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
		}
		return;
	}

	UIViewController *top = presenter;
	while (top.presentedViewController)
		top = top.presentedViewController;
	[top presentViewController:picker animated:YES completion:nil];
}

@implementation TGImagePresenter

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
			   anchorRect:(CGRect)anchorRect
				   inView:(UIView *)view
			   completion:(TGImagePresenterCompletion)completion
{
	TGImagePresenterShowPicker(presenter, sourceType, mediaTypes, allowsEditing, anchorRect, view, nil, nil, completion);
}

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
			   anchorRect:(CGRect)anchorRect
				   inView:(UIView *)view
				configure:(void (^)(UIImagePickerController *picker))configure
			   completion:(TGImagePresenterCompletion)completion
{
	TGImagePresenterShowPicker(presenter, sourceType, mediaTypes, allowsEditing, anchorRect, view, nil, configure, completion);
}

+ (void)presentPickerFrom:(UIViewController *)presenter
			   sourceType:(UIImagePickerControllerSourceType)sourceType
			   mediaTypes:(NSArray *)mediaTypes
			allowsEditing:(BOOL)allowsEditing
		  barButtonItem:(UIBarButtonItem *)barButtonItem
			   completion:(TGImagePresenterCompletion)completion
{
	TGImagePresenterShowPicker(presenter, sourceType, mediaTypes, allowsEditing, CGRectZero, nil, barButtonItem, nil, completion);
}

+ (void)presentActivityItems:(NSArray *)items
						from:(UIViewController *)presenter
				  anchorRect:(CGRect)anchorRect
					  inView:(UIView *)view
{
	UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[presenter presentViewController:activity animated:YES completion:nil];
		return;
	}
	NSCAssert(view != nil && !CGRectIsEmpty(anchorRect), @"an iPad share popover needs the rect of the control it opens from");
	[TGImagePresenter presentActivityPopover:activity barButtonItem:nil anchorRect:anchorRect inView:view];
}

+ (void)presentActivityItems:(NSArray *)items
						from:(UIViewController *)presenter
			   barButtonItem:(UIBarButtonItem *)barButtonItem
{
	UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[presenter presentViewController:activity animated:YES completion:nil];
		return;
	}
	NSCAssert(barButtonItem != nil, @"an iPad share popover needs the bar button item it opens from");
	[TGImagePresenter presentActivityPopover:activity barButtonItem:barButtonItem anchorRect:CGRectZero inView:nil];
}

+ (void)presentActivityPopover:(UIActivityViewController *)activity barButtonItem:(UIBarButtonItem *)barButtonItem anchorRect:(CGRect)anchorRect inView:(UIView *)view {
	TGImagePresenterSession *session = [[TGImagePresenterSession alloc] init];
	UIPopoverController *popover = [[UIPopoverController alloc] initWithContentViewController:activity];
	popover.delegate = session;
	session.content = activity;
	session.popover = popover;
	objc_setAssociatedObject(activity, &TGImagePresenterSessionKey, session, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	if (barButtonItem != nil)
		[popover presentPopoverFromBarButtonItem:barButtonItem permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
	else
		[popover presentPopoverFromRect:anchorRect inView:view permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
}

@end
