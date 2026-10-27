#import "TGForwardPicker.h"

#import "TGForwardPickerDataSource.h"
#import "TGForwardPickerScreen.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const CGFloat kToolbarHeight = 44.0f;
static const CGFloat kGroupButtonWidth = 80.0f;
static const CGFloat kGroupSeparatorWidth = 2.0f;
static const CGFloat kGroupButtonHeight = 30.0f;

static UIImage *TGForwardStretchImage(NSString *name, int leftCap) {
	UIImage *raw = [UIImage imageNamed:name];
	return [raw stretchableImageWithLeftCapWidth:leftCap topCapHeight:0];
}

@interface TGForwardPicker ()

@property (nonatomic, strong) TGForwardPickerDataSource *source;
@property (nonatomic, strong) UIView *toolbarContainerView;
@property (nonatomic, strong) NSMutableArray *groupButtons;
@property (nonatomic, strong) NSMutableArray *groupSeparators;
@property (nonatomic, assign) CGFloat chatsOffset;
@property (nonatomic, assign) CGFloat contactsOffset;

@end

@implementation TGForwardPicker

- (instancetype)init {
	TGForwardPickerDataSource *source = [[TGForwardPickerDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGForwardPickerScreenBuild(source); } style:TGForwardPickerScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source loadSources];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	self.bottomOverlayHeight = kToolbarHeight;
	[self buildToolbar];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (!self.requiredKind.length) {
		UIView *host = self.navigationController.view ?: self.view;
		CGRect frame = self.toolbarContainerView.frame;
		frame.origin.y = host.bounds.size.height - kToolbarHeight;
		frame.size.width = host.bounds.size.width;
		self.toolbarContainerView.frame = frame;
		[host addSubview:self.toolbarContainerView];
	}
	[self.source reloadRows];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.toolbarContainerView removeFromSuperview];
}

- (void)buildToolbar {
	CGRect bounds = self.view.bounds;
	self.toolbarContainerView = [[UIView alloc] initWithFrame:
			CGRectMake(0, bounds.size.height - kToolbarHeight, bounds.size.width, kToolbarHeight)];
	self.toolbarContainerView.autoresizingMask =
		UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	UIImage *footer = [UIImage imageNamed:@"Footer.png"];
	if (footer)
		self.toolbarContainerView.backgroundColor = [UIColor colorWithPatternImage:footer];
	else
		self.toolbarContainerView.backgroundColor = [[TGTheme shared] inputBarColour];

	self.groupButtons = [[NSMutableArray alloc] init];
	self.groupSeparators = [[NSMutableArray alloc] init];

	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_Conversation_ForwardChats(),
			TGStr_Conversation_ForwardContacts(), nil];
	CGFloat overallWidth = kGroupButtonWidth * titles.count + kGroupSeparatorWidth * (titles.count - 1);
	CGFloat originX = (CGFloat)(int)((bounds.size.width - overallWidth) / 2);
	CGFloat originY = (CGFloat)(int)((kToolbarHeight - kGroupButtonHeight) / 2);

	UIView *group = [[UIView alloc] initWithFrame:
			CGRectMake(originX, originY, overallWidth, kGroupButtonHeight)];
	group.autoresizingMask =
		UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;

	UIColor *shadowColour = [UIColor colorWithRed:0x0e / 255.0f green:0x28 / 255.0f
											 blue:0x4d / 255.0f
											alpha:0.4f];

	CGFloat currentX = 0;
	for (NSInteger i = 0; i < titles.count; i++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.exclusiveTouch = YES;
		button.frame = CGRectMake(currentX, 0, kGroupButtonWidth, kGroupButtonHeight);
		button.tag = (NSInteger)i;
		[button setTitle:[titles objectAtIndex:i] forState:UIControlStateNormal];
		button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateSelected];
		[button setTitleShadowColor:shadowColour forState:UIControlStateNormal];
		[button setTitleShadowColor:shadowColour forState:UIControlStateHighlighted];
		[button setTitleShadowColor:shadowColour forState:UIControlStateSelected];
		button.titleLabel.shadowOffset = CGSizeMake(0, -1);
		button.adjustsImageWhenDisabled = NO;
		button.adjustsImageWhenHighlighted = NO;
		[button addTarget:self action:@selector(groupButtonPressed:)
			forControlEvents:UIControlEventTouchDown];
		[group addSubview:button];
		[self.groupButtons addObject:button];

		currentX += kGroupButtonWidth;

		if (i + 1 < titles.count) {
			UIView *separator = [[UIView alloc] initWithFrame:
					CGRectMake(currentX, 0, kGroupSeparatorWidth, kGroupButtonHeight)];
			NSArray *names = [NSArray arrayWithObjects:@"ButtonGroupDivider.png",
				@"ButtonGroupDivider_LeftHighlighted.png",
				@"ButtonGroupDivider_RightHighlighted.png", nil];
			for (NSInteger j = 0; j < names.count; j++) {
				UIImageView *layer = [[UIImageView alloc] initWithImage:
						TGForwardStretchImage([names objectAtIndex:j], 6)];
				layer.tag = (NSInteger)(100 + j);
				layer.frame = separator.bounds;
				layer.alpha = (j == 0) ? 1.0f : 0.0f;
				layer.autoresizingMask =
					UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
				[separator addSubview:layer];
			}
			[group addSubview:separator];
			[self.groupSeparators addObject:separator];
			currentX += kGroupSeparatorWidth;
		}
	}

	[self.toolbarContainerView addSubview:group];
	[self updateGroupImages];
}

- (void)updateGroupImages {
	NSInteger mode = self.source.mode;
	NSInteger count = self.groupButtons.count;
	for (NSInteger i = 0; i < count; i++) {
		UIButton *button = [self.groupButtons objectAtIndex:i];
		NSString *normalName = @"ButtonGroupCenter.png";
		NSString *highlightedName = @"ButtonGroupCenter_Highlighted.png";
		int leftCap = 1;
		if (i == 0) {
			normalName = @"ButtonGroupLeft.png";
			highlightedName = @"ButtonGroupLeft_Highlighted.png";
			leftCap = 8;
		} else if (i == count - 1) {
			normalName = @"ButtonGroupRight.png";
			highlightedName = @"ButtonGroupRight_Highlighted.png";
			leftCap = 1;
		}

		UIImage *normal = TGForwardStretchImage(normalName, leftCap);
		UIImage *highlighted = TGForwardStretchImage(highlightedName, leftCap);
		UIImage *shown = (i == mode) ? highlighted : normal;
		[button setBackgroundImage:shown forState:UIControlStateNormal];
		[button setBackgroundImage:shown forState:UIControlStateHighlighted];
	}

	for (NSInteger i = 0; i < self.groupSeparators.count; i++) {
		UIView *separator = [self.groupSeparators objectAtIndex:i];
		UIView *normal = [separator viewWithTag:100];
		UIView *leftLit = [separator viewWithTag:101];
		UIView *rightLit = [separator viewWithTag:102];
		UIView *shown = normal;
		if (mode == i)
			shown = leftLit;
		else if (mode == i + 1)
			shown = rightLit;
		shown.alpha = 1.0f;
		[separator bringSubviewToFront:shown];
		if (normal != shown)
			normal.alpha = 0.0f;
		if (leftLit != shown)
			leftLit.alpha = 0.0f;
		if (rightLit != shown)
			rightLit.alpha = 0.0f;
	}
}

- (void)groupButtonPressed:(UIButton *)button {
	NSInteger mode = self.source.mode;
	if (mode == button.tag)
		return;

	if (mode == 0)
		self.chatsOffset = self.tableView.contentOffset.y;
	else
		self.contactsOffset = self.tableView.contentOffset.y;

	[self.source selectMode:button.tag];
	[self updateGroupImages];
	CGFloat offset = (button.tag == 0) ? self.chatsOffset : self.contactsOffset;
	[self.tableView setContentOffset:CGPointMake(0, offset) animated:NO];
}

@end
