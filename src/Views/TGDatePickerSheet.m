#import "TGDatePickerSheet.h"

static const CGFloat TGDatePickerSheetEdgeInset = 16.0f;
static const NSTimeInterval TGDatePickerSheetAnimationDuration = 0.25;
static NSMutableSet *TGDatePickerSheetLive;

@interface TGDatePickerSheet () <UIPopoverControllerDelegate>

@property (nonatomic, assign) BOOL presented;
@property (nonatomic, strong) UIView *container;
@property (nonatomic, strong) UIToolbar *toolbar;
@property (nonatomic, strong) UIView *switchRow;
@property (nonatomic, strong) UILabel *switchLabel;
@property (nonatomic, strong) UISwitch *switchControl;
@property (nonatomic, strong) UIDatePicker *picker;
@property (nonatomic, strong) UIControl *dimmer;
@property (nonatomic, strong) UIPopoverController *popover;

@end

@implementation TGDatePickerSheet

- (instancetype)initWithDatePickerMode:(UIDatePickerMode)datePickerMode {
	self = [super init];
	if (self)
		_datePickerMode = datePickerMode;
	return self;
}

- (void)setDoneTitle:(NSString *)doneTitle {
	_doneTitle = [doneTitle copy];
	[self rebuildToolbarItems];
}

- (void)setOtherTitle:(NSString *)otherTitle {
	_otherTitle = [otherTitle copy];
	[self rebuildToolbarItems];
}

- (void)showFromRect:(CGRect)rect inView:(UIView *)view {
	if (!view || ![self beginPresentation])
		return;
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad)
		[self presentPopoverFromRect:rect inView:view];
	else
		[self presentInHost:view.window ?: [[UIApplication sharedApplication] keyWindow]];
}

- (void)showFromBarButtonItem:(UIBarButtonItem *)item inView:(UIView *)view {
	if (!item || !view || ![self beginPresentation])
		return;
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad)
		[self presentPopoverFromBarButtonItem:item];
	else
		[self presentInHost:view.window ?: [[UIApplication sharedApplication] keyWindow]];
}

- (BOOL)beginPresentation {
	if (self.presented)
		return NO;
	self.presented = YES;
	[self buildControls];
	if (!TGDatePickerSheetLive)
		TGDatePickerSheetLive = [NSMutableSet set];
	[TGDatePickerSheetLive addObject:self];
	return YES;
}

- (void)buildControls {
	self.container = [[UIView alloc] init];
	self.container.backgroundColor = [UIColor groupTableViewBackgroundColor];
	self.container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	self.toolbar = [[UIToolbar alloc] init];
	self.toolbar.barStyle = UIBarStyleBlackTranslucent;
	[self rebuildToolbarItems];
	[self.container addSubview:self.toolbar];

	if (self.switchTitle.length) {
		self.switchRow = [[UIView alloc] init];
		self.switchLabel = [[UILabel alloc] init];
		self.switchLabel.backgroundColor = [UIColor clearColor];
		self.switchLabel.font = [UIFont systemFontOfSize:[UIFont labelFontSize]];
		self.switchLabel.text = self.switchTitle;
		self.switchControl = [[UISwitch alloc] init];
		self.switchControl.on = self.switchOn;
		[self.switchRow addSubview:self.switchLabel];
		[self.switchRow addSubview:self.switchControl];
		[self.container addSubview:self.switchRow];
	}

	self.picker = [[UIDatePicker alloc] init];
	self.picker.datePickerMode = self.datePickerMode;
	if (self.minuteInterval > 0)
		self.picker.minuteInterval = self.minuteInterval;
	self.picker.minimumDate = self.minimumDate;
	self.picker.maximumDate = self.maximumDate;
	self.picker.countDownDuration = self.countDownDuration;
	if (self.date)
		self.picker.date = self.date;
	[self.picker addTarget:self action:@selector(pickerValueChanged) forControlEvents:UIControlEventValueChanged];
	[self.container addSubview:self.picker];
}

- (CGFloat)layoutInWidth:(CGFloat)width {
	CGFloat toolbarHeight = [self.toolbar sizeThatFits:CGSizeMake(width, 0.0f)].height;
	self.toolbar.frame = CGRectMake(0.0f, 0.0f, width, toolbarHeight);
	CGFloat y = toolbarHeight;

	if (self.switchRow) {
		CGSize switchSize = [self.switchControl sizeThatFits:CGSizeZero];
		self.switchRow.frame = CGRectMake(0.0f, y, width, toolbarHeight);
		self.switchControl.frame = CGRectMake(width - switchSize.width - TGDatePickerSheetEdgeInset,
			(toolbarHeight - switchSize.height) / 2.0f, switchSize.width, switchSize.height);
		self.switchLabel.frame = CGRectMake(TGDatePickerSheetEdgeInset, 0.0f,
			width - switchSize.width - 2.0f * TGDatePickerSheetEdgeInset, toolbarHeight);
		y += toolbarHeight;
	}

	CGFloat pickerHeight = [self.picker sizeThatFits:CGSizeZero].height;
	self.picker.frame = CGRectMake(0.0f, y, width, pickerHeight);
	y += pickerHeight;

	self.container.frame = CGRectMake(0.0f, 0.0f, width, y);
	return y;
}

- (void)presentInHost:(UIView *)host {
	CGRect bounds = host.bounds;
	CGFloat height = [self layoutInWidth:bounds.size.width];

	self.dimmer = [[UIControl alloc] initWithFrame:bounds];
	self.dimmer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.dimmer.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.4f];
	self.dimmer.alpha = 0.0f;
	[self.dimmer addTarget:self action:@selector(cancelPressed) forControlEvents:UIControlEventTouchUpInside];

	CGRect shown = CGRectMake(0.0f, bounds.size.height - height, bounds.size.width, height);
	self.container.frame = CGRectOffset(shown, 0.0f, height);
	[host addSubview:self.dimmer];
	[host addSubview:self.container];

	[UIView animateWithDuration:TGDatePickerSheetAnimationDuration
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseOut
					 animations:^{
						 self.dimmer.alpha = 1.0f;
						 self.container.frame = shown;
					 }
					 completion:nil];
}

- (UIPopoverController *)makePopover {
	CGFloat width = [self.picker sizeThatFits:CGSizeZero].width;
	CGFloat height = [self layoutInWidth:width];
	CGSize size = CGSizeMake(width, height);

	UIViewController *content = [[UIViewController alloc] init];
	content.view = self.container;
	content.contentSizeForViewInPopover = size;

	UIPopoverController *popover = [[UIPopoverController alloc] initWithContentViewController:content];
	popover.delegate = self;
	popover.popoverContentSize = size;
	self.popover = popover;
	return popover;
}

- (void)presentPopoverFromRect:(CGRect)rect inView:(UIView *)view {
	[[self makePopover] presentPopoverFromRect:rect inView:view permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
}

- (void)presentPopoverFromBarButtonItem:(UIBarButtonItem *)item {
	[[self makePopover] presentPopoverFromBarButtonItem:item permittedArrowDirections:UIPopoverArrowDirectionAny animated:YES];
}

- (void)rebuildToolbarItems {
	if (!self.toolbar)
		return;

	UIBarButtonItem *cancel = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
							 target:self
							 action:@selector(cancelPressed)];
	NSMutableArray *items = [NSMutableArray arrayWithObject:cancel];
	if (self.otherTitle.length)
		[items addObject:[[UIBarButtonItem alloc] initWithTitle:self.otherTitle
														  style:UIBarButtonItemStylePlain
														 target:self
														 action:@selector(otherPressed)]];
	[items addObject:[[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
							 target:nil
							 action:nil]];
	UIBarButtonItem *done = self.doneTitle.length
		? [[UIBarButtonItem alloc] initWithTitle:self.doneTitle
										   style:UIBarButtonItemStyleDone
										  target:self
										  action:@selector(donePressed)]
		: [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
														target:self
														action:@selector(donePressed)];
	[items addObject:done];
	self.toolbar.items = items;
}

- (void)pickerValueChanged {
	[self syncFromControls];
	if (self.dateChanged)
		self.dateChanged(self);
}

- (void)syncFromControls {
	if (!self.picker)
		return;
	if (self.datePickerMode == UIDatePickerModeCountDownTimer)
		self.countDownDuration = self.picker.countDownDuration;
	else
		self.date = self.picker.date;
	if (self.switchControl)
		self.switchOn = self.switchControl.on;
}

- (void)cancelPressed {
	[self finishWithAction:TGDatePickerSheetActionCancel popoverDismissed:NO];
}

- (void)donePressed {
	[self finishWithAction:TGDatePickerSheetActionDone popoverDismissed:NO];
}

- (void)otherPressed {
	[self finishWithAction:TGDatePickerSheetActionOther popoverDismissed:NO];
}

- (void)popoverControllerDidDismissPopover:(UIPopoverController *)popoverController {
	[self finishWithAction:TGDatePickerSheetActionCancel popoverDismissed:YES];
}

- (void)finishWithAction:(TGDatePickerSheetAction)action popoverDismissed:(BOOL)popoverDismissed {
	if (!self.presented)
		return;
	self.presented = NO;
	[self syncFromControls];

	if (self.popover) {
		UIPopoverController *popover = self.popover;
		self.popover = nil;
		if (!popoverDismissed)
			[popover dismissPopoverAnimated:YES];
	} else {
		[self removeSheetViewsAnimated];
	}

	self.picker = nil;
	self.switchControl = nil;
	self.switchLabel = nil;
	self.switchRow = nil;
	self.toolbar = nil;
	self.container = nil;

	[TGDatePickerSheetLive removeObject:self];

	TGDatePickerSheetCompletion completion = self.completion;
	self.completion = nil;
	self.dateChanged = nil;
	if (completion)
		completion(self, action);
}

- (void)removeSheetViewsAnimated {
	UIView *container = self.container;
	UIView *dimmer = self.dimmer;
	self.dimmer = nil;

	CGRect hidden = container.frame;
	hidden.origin.y = container.superview.bounds.size.height;
	[UIView animateWithDuration:TGDatePickerSheetAnimationDuration
						  delay:0.0
						options:UIViewAnimationOptionCurveEaseIn
					 animations:^{
						 container.frame = hidden;
						 dimmer.alpha = 0.0f;
					 }
					 completion:^(BOOL finished) {
						 [container removeFromSuperview];
						 [dimmer removeFromSuperview];
					 }];
}

@end
