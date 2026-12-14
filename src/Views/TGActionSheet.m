#import "TGActionSheet.h"
#import "TGVisiblePanels.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGActionSheetAction

- (instancetype)initWithTitle:(NSString *)title action:(NSString *)action {
	return [self initWithTitle:title action:action type:TGActionSheetActionTypeGeneric];
}

- (instancetype)initWithTitle:(NSString *)title action:(NSString *)action type:(TGActionSheetActionType)type {
	self = [super init];
	if (self != nil) {
		_title = title;
		_action = action;
		_type = type;
	}
	return self;
}

+ (instancetype)actionWithTitle:(NSString *)title handler:(void (^)(void))handler {
	TGActionSheetAction *action = [[TGActionSheetAction alloc] initWithTitle:title action:nil];
	action.handler = handler;
	return action;
}

@end

@interface TGActionSheet () <UIActionSheetDelegate, TGVisiblePanel>

@property (nonatomic, weak) id target;
@property (nonatomic, copy) void (^actionBlock)(id target, NSString *action);
@property (nonatomic, strong) NSArray *actions;

@end

static NSMutableSet *TGActionSheetRetainedSheets(void) {
	static NSMutableSet *sheets = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		sheets = [[NSMutableSet alloc] init];
	});
	return sheets;
}

static TGActionSheet *TGActionSheetConfirmation(NSString *title, NSString *destructiveTitle, void (^completion)(void), void (^cancelled)(void)) {
	TGActionSheetAction *destructive = [[TGActionSheetAction alloc] initWithTitle:destructiveTitle action:nil type:TGActionSheetActionTypeDestructive];
	destructive.handler = completion;
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = cancelled;
	return [[TGActionSheet alloc] initWithTitle:title actions:@[ destructive, cancel ] actionBlock:nil target:nil];
}

@implementation TGActionSheet

+ (void)confirmDestructiveWithTitle:(NSString *)title destructiveTitle:(NSString *)destructiveTitle fromRect:(CGRect)rect inView:(UIView *)view completion:(void (^)(void))completion cancelled:(void (^)(void))cancelled {
	[self presentRetainedSheet:TGActionSheetConfirmation(title, destructiveTitle, completion, cancelled) fromRect:rect inView:view];
}

+ (void)confirmDestructiveWithTitle:(NSString *)title destructiveTitle:(NSString *)destructiveTitle fromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)view completion:(void (^)(void))completion cancelled:(void (^)(void))cancelled {
	[self presentRetainedSheet:TGActionSheetConfirmation(title, destructiveTitle, completion, cancelled) fromBarButtonItem:barButtonItem inView:view];
}

+ (void)presentRetainedSheet:(TGActionSheet *)sheet fromRect:(CGRect)rect inView:(UIView *)view {
	[TGActionSheetRetainedSheets() addObject:sheet];
	[sheet tg_showFromRect:rect inView:view];
}

+ (void)presentRetainedSheet:(TGActionSheet *)sheet fromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)view {
	[TGActionSheetRetainedSheets() addObject:sheet];
	[sheet tg_showFromBarButtonItem:barButtonItem inView:view];
}

- (instancetype)initWithTitle:(NSString *)title actions:(NSArray *)actions actionBlock:(void (^)(id target, NSString *action))actionBlock target:(id)target {
	NSString *sheetTitle = title.length == 0 ? nil : title;

	self = [super initWithTitle:sheetTitle delegate:self cancelButtonTitle:nil destructiveButtonTitle:nil otherButtonTitles:nil];
	if (self != nil) {
		self.delegate = self;
		self.actionSheetStyle = UIActionSheetStyleDefault;

		NSMutableArray *orderedActions = [[NSMutableArray alloc] init];
		TGActionSheetAction *cancelAction = nil;
		bool hasDestructive = false;

		for (id item in actions) {
			if (![item isKindOfClass:[TGActionSheetAction class]])
				continue;

			TGActionSheetAction *action = (TGActionSheetAction *)item;
			if (action.title.length == 0)
				continue;

			if (action.type == TGActionSheetActionTypeCancel) {
				if (cancelAction == nil)
					cancelAction = action;
				continue;
			}

			if (action.type == TGActionSheetActionTypeDestructive) {
				if (hasDestructive)
					action.type = TGActionSheetActionTypeGeneric;
				else
					hasDestructive = true;
			}

			[orderedActions addObject:action];
		}

		if (cancelAction == nil)
			cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];

		[orderedActions addObject:cancelAction];

		_actions = orderedActions;

		self.cancelButtonIndex = -1;
		self.destructiveButtonIndex = -1;

		for (TGActionSheetAction *action in _actions) {
			NSInteger buttonIndex = [self addButtonWithTitle:action.title];
			if (action.type == TGActionSheetActionTypeCancel)
				self.cancelButtonIndex = buttonIndex;
			else if (action.type == TGActionSheetActionTypeDestructive)
				self.destructiveButtonIndex = buttonIndex;
		}

		self.actionBlock = actionBlock;
		self.target = target;
	}
	return self;
}

- (void)actionSheet:(UIActionSheet *)__unused actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex < 0 || buttonIndex >= (NSInteger)_actions.count)
		return;

	TGActionSheetAction *item = (TGActionSheetAction *)_actions[buttonIndex];
	if (item.handler != nil)
		item.handler();

	NSString *action = item.action;
	if (action == nil)
		return;

	id target = _target;
	if (target == nil)
		return;

	if (_actionBlock != nil)
		_actionBlock(target, action);
}

- (void)actionSheetCancel:(UIActionSheet *)__unused actionSheet {
	if (self.cancelButtonIndex >= 0 && self.cancelButtonIndex < (NSInteger)_actions.count)
		[self actionSheet:self clickedButtonAtIndex:self.cancelButtonIndex];
}

- (void)actionSheet:(UIActionSheet *)__unused actionSheet willPresentActionSheet:(UIActionSheet *)__unused sheet {
	TGVisiblePanelRegister(self);
}

- (void)actionSheet:(UIActionSheet *)__unused actionSheet didDismissWithButtonIndex:(NSInteger)__unused buttonIndex {
	TGVisiblePanelUnregister(self);
	self.delegate = nil;
	self.actionBlock = nil;
	self.target = nil;
	[TGActionSheetRetainedSheets() removeObject:self];
}

- (void)closeWithoutAction {
	TGVisiblePanelUnregister(self);
	self.delegate = nil;
	[self dismissWithClickedButtonIndex:self.cancelButtonIndex animated:NO];
}

- (BOOL)canBecomeFirstResponder {
	return false;
}

- (BOOL)resignFirstResponder {
	return false;
}

@end

@implementation UIActionSheet (TGPopoverPresentation)

- (void)tg_showFromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)view {
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
		NSAssert(barButtonItem != nil, @"an iPad action sheet needs the bar button item it opens from");
		[self showFromBarButtonItem:barButtonItem animated:YES];
		return;
	}
	[self showInView:view];
}

- (void)tg_showFromRect:(CGRect)rect inView:(UIView *)view {
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
		NSAssert(view != nil && !CGRectIsEmpty(rect), @"an iPad action sheet needs the rect of the row or control it opens from");
		[self showFromRect:rect inView:view animated:YES];
		return;
	}
	[self showInView:view];
}

@end
