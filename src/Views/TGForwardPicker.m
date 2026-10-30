#import "TGForwardPicker.h"

#import "TGForwardPickerDataSource.h"
#import "TGForwardPickerScreen.h"
#import "TGSegmentedSwitch.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const CGFloat kToolbarHeight = 44.0f;
static const CGFloat kGroupButtonWidth = 80.0f;
static const CGFloat kGroupSeparatorWidth = 2.0f;
static const CGFloat kGroupButtonHeight = 30.0f;

@interface TGForwardPicker ()

@property (nonatomic, strong) TGForwardPickerDataSource *source;
@property (nonatomic, strong) UIView *toolbarContainerView;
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

	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_Conversation_ForwardChats(),
			TGStr_Conversation_ForwardContacts(), nil];
	CGFloat overallWidth = kGroupButtonWidth * titles.count + kGroupSeparatorWidth * (titles.count - 1);
	CGFloat originX = (CGFloat)(int)((bounds.size.width - overallWidth) / 2);
	CGFloat originY = (CGFloat)(int)((kToolbarHeight - kGroupButtonHeight) / 2);

	TGSegmentedSwitch *modeSwitch = [[TGSegmentedSwitch alloc] initWithStyle:TGSegmentedStyleButtonGroup divided:NO];
	modeSwitch.firesOnTouchDown = YES;
	modeSwitch.titles = titles;
	modeSwitch.selectedSegmentIndex = self.source.mode;
	modeSwitch.frame = CGRectMake(originX, originY, overallWidth, kGroupButtonHeight);
	modeSwitch.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	[modeSwitch addTarget:self action:@selector(modeSwitchChanged:) forControlEvents:UIControlEventValueChanged];
	[self.toolbarContainerView addSubview:modeSwitch];
}

- (void)modeSwitchChanged:(TGSegmentedSwitch *)modeSwitch {
	if (self.source.mode == 0)
		self.chatsOffset = self.tableView.contentOffset.y;
	else
		self.contactsOffset = self.tableView.contentOffset.y;

	[self.source selectMode:modeSwitch.selectedSegmentIndex];
	CGFloat offset = (modeSwitch.selectedSegmentIndex == 0) ? self.chatsOffset : self.contactsOffset;
	[self.tableView setContentOffset:CGPointMake(0, offset) animated:NO];
}

@end
