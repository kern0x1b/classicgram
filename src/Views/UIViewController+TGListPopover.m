#import "UIViewController+TGListPopover.h"
#import <objc/runtime.h>

static char TGListPopoverOnContentKey;
static char TGListPopoverOnPresenterKey;
static char TGListPopoverDelegateKey;

@interface TGListPopoverDismissal : NSObject <UIPopoverControllerDelegate>

@property (nonatomic, weak) UIViewController *presenter;
@property (nonatomic, weak) UIViewController *content;

@end

@implementation TGListPopoverDismissal

- (void)popoverControllerDidDismissPopover:(UIPopoverController *)popover {
	[self forgetPopover:popover];
}

- (void)forgetPopover:(UIPopoverController *)popover {
	UIViewController *presenter = self.presenter;
	if (presenter != nil && objc_getAssociatedObject(presenter, &TGListPopoverOnPresenterKey) == popover)
		objc_setAssociatedObject(presenter, &TGListPopoverOnPresenterKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	UIViewController *content = self.content;
	if (content != nil && objc_getAssociatedObject(content, &TGListPopoverOnContentKey) == popover)
		objc_setAssociatedObject(content, &TGListPopoverOnContentKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@end

@implementation UIViewController (TGListPopover)

- (UIPopoverController *)tg_listPopoverForContent:(UIViewController *)content {
	UIPopoverController *popover = [[UIPopoverController alloc] initWithContentViewController:content];
	TGListPopoverDismissal *dismissal = [[TGListPopoverDismissal alloc] init];
	dismissal.presenter = self;
	dismissal.content = content;
	popover.delegate = dismissal;
	objc_setAssociatedObject(popover, &TGListPopoverDelegateKey, dismissal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	objc_setAssociatedObject(self, &TGListPopoverOnPresenterKey, popover, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	objc_setAssociatedObject(content, &TGListPopoverOnContentKey, popover, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	return popover;
}

- (void)tg_presentListController:(UIViewController *)content fromRect:(CGRect)rect inView:(UIView *)view {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[self presentViewController:content animated:YES completion:nil];
		return;
	}
	NSAssert(view != nil && !CGRectIsEmpty(rect), @"an iPad list popover needs the rect of the control it opens from");
	UIPopoverController *popover = [self tg_listPopoverForContent:content];
	[popover presentPopoverFromRect:rect inView:view permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
}

- (void)tg_presentListController:(UIViewController *)content fromBarButtonItem:(UIBarButtonItem *)item {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[self presentViewController:content animated:YES completion:nil];
		return;
	}
	NSAssert(item != nil, @"an iPad list popover needs the bar button item it opens from");
	UIPopoverController *popover = [self tg_listPopoverForContent:content];
	[popover presentPopoverFromBarButtonItem:item permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
}

- (void)tg_dismissListControllerAnimated:(BOOL)animated completion:(void (^)(void))completion {
	UIPopoverController *popover = nil;
	UIViewController *controller = self;
	while (controller != nil && popover == nil) {
		popover = objc_getAssociatedObject(controller, &TGListPopoverOnContentKey);
		if (popover == nil)
			popover = objc_getAssociatedObject(controller, &TGListPopoverOnPresenterKey);
		controller = controller.navigationController;
	}
	if (popover == nil) {
		[self dismissViewControllerAnimated:animated completion:completion];
		return;
	}
	TGListPopoverDismissal *dismissal = objc_getAssociatedObject(popover, &TGListPopoverDelegateKey);
	[dismissal forgetPopover:popover];
	[popover dismissPopoverAnimated:animated];
	if (completion)
		completion();
}

@end
