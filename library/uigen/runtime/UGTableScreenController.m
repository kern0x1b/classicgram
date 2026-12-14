#import "UGTableScreenController.h"
#import "UGSegmentedSwitch.h"
#import "UGTableBarItem.h"
#import "UGTableOption.h"
#import "UGTableRow.h"
#import "UGTableScreenLayout.h"
#import "UGTableSlot.h"
#import "UGTableSection.h"
#import "UGTableKit.h"
#import "UGPhotoViewer.h"

@interface UGTableGroupedInsetProbe : NSObject <UITableViewDataSource>
@end

@implementation UGTableGroupedInsetProbe

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
}

@end

@interface UGTableScreenController () <UGTableScreenOwner, UISearchBarDelegate, UITextFieldDelegate, UITextViewDelegate>
@property (nonatomic, strong, readwrite) UGTableScreen *screen;
@property (nonatomic, assign, readwrite) CGRect selectedRowRect;
@property (nonatomic, assign, readwrite) CGFloat groupedInset;
@property (nonatomic, assign) CGFloat groupedInsetWidth;
@property (nonatomic, assign) CGFloat laidOutWidth;
@property (nonatomic, strong) UGTableGroupedInsetProbe *groupedInsetProbe;
@property (nonatomic, copy) UGTableScreenBuilder tableBuildScreen;
@property (nonatomic, assign) UGTableStyle tableStyle;
@property (nonatomic, copy) NSString *rowCopiedIdentifier;
@property (nonatomic, strong) id tableChoiceSheet;
@property (nonatomic, assign) BOOL tableRequestingMore;
@property (nonatomic, strong) UISearchBar *tableSearchBar;
@property (nonatomic, strong) UIView *tableSearchHeader;
@property (nonatomic, strong) UILabel *tableSearchStatusLabel;
@property (nonatomic, strong) UIView *tableEmptyView;
@property (nonatomic, assign) CGFloat tableHeaderHeight;
@property (nonatomic, assign) CGFloat tableChromeWidth;
@property (nonatomic, strong) UGSegmentedSwitch *tableSegmentedControl;
@property (nonatomic, strong) UIView *tableSegmentedBar;
@property (nonatomic, strong) UIView *tableHeaderContainer;
@property (nonatomic, strong) UIView *tableFooterContainer;
@property (nonatomic, strong) id<UGTableSlotData> tableFooterSlotShown;
@property (nonatomic, strong) UGPhotoViewer *tablePhotoViewer;
@property (nonatomic, weak) UIView *tablePhotoSourceView;
@property (nonatomic, strong) UIView *tableBottomBar;
@property (nonatomic, strong) UIView *tableBottomBarLine;
@property (nonatomic, strong) UIButton *tableBottomButton;
@property (nonatomic, assign) UGTableButtonKind tableBottomButtonKind;
@property (nonatomic, assign) BOOL rowRevealedChecked;
@property (nonatomic, strong) NSMutableDictionary *tableDebounceGenerations;
@end

static const CGFloat kUGTableScreenTextFieldWidth = 180;
static const CGFloat kUGTableScreenRowInset = 15;
static const CGFloat kUGTableScreenMarkerSize = 34;
static const CGFloat kUGTableScreenMarkerSpace = 44;
static const CGFloat kUGTableScreenMarkerUnmarkedAlpha = 0.22f;
static const CGFloat kUGTableScreenBottomBarHeight = 60;
static const NSInteger kUGTableScreenLoadMoreThreshold = 3;
static const NSInteger kUGTableScreenPrefixTag = 0x7450;
static const NSInteger kUGTableScreenColumnTag = 0x7451;
static const NSInteger kUGTableScreenTextAreaHintTag = 0x7452;
static const CGFloat kUGTableScreenTextAreaPadding = 8;
static const CGFloat kUGTableScreenTextAreaMinHeight = 44;
static const CGFloat kUGTableScreenTextAreaMaxHeight = 150;
static const CGFloat kUGTableScreenRemoveIndent = 38;
static const CGFloat kUGTableScreenMultilineTextHeight = 120;
static const NSInteger kUGTableScreenMultilineTag = 0x7452;
static const NSInteger kUGTableScreenPlaceholderTag = 0x7453;

static UITableViewCell *UGTableScreenCellContaining(UIView *view) {
	while (view && ![view isKindOfClass:[UITableViewCell class]])
		view = view.superview;
	return (UITableViewCell *)view;
}

static UITextField *UGTableScreenFieldInCell(UITableViewCell *cell) {
	for (UIView *view in cell.contentView.subviews) {
		if ([view isKindOfClass:[UITextField class]])
			return (UITextField *)view;
	}
	return [cell.accessoryView isKindOfClass:[UITextField class]] ? (UITextField *)cell.accessoryView : nil;
}

static UITextAutocapitalizationType UGTableScreenAutocapitalization(UGTableTextCapitalization capitalization) {
	switch (capitalization) {
		case UGTableTextCapitalizationWords:
			return UITextAutocapitalizationTypeWords;
		case UGTableTextCapitalizationSentences:
			return UITextAutocapitalizationTypeSentences;
		case UGTableTextCapitalizationAllCharacters:
			return UITextAutocapitalizationTypeAllCharacters;
		case UGTableTextCapitalizationNone:
			return UITextAutocapitalizationTypeNone;
	}
	return UITextAutocapitalizationTypeNone;
}

static void UGTableScreenShakeField(UITextField *field, CGRect original, NSInteger swings) {
	if (swings <= 0) {
		field.frame = original;
		return;
	}
	CGRect moved = original;
	moved.origin.x = original.origin.x + ((swings % 2 == 0) ? 4.0f : -4.0f);
	[UIView animateWithDuration:0.05 animations:^{
		field.frame = moved;
	} completion:^(__unused BOOL finished) {
		UGTableScreenShakeField(field, original, swings - 1);
	}];
}

static UIFont *UGTableTextFont(UGTableTextStyle style, UIFont *kindDefault) {
	if (style == UGTableTextStyleSystem)
		return nil;
	if (style == UGTableTextStyleBold17)
		return [UIFont boldSystemFontOfSize:17];
	if (style == UGTableTextStyleRegular15)
		return [UIFont systemFontOfSize:15];
	if (style == UGTableTextStyleRegular12)
		return [UIFont systemFontOfSize:12];
	if (style == UGTableTextStyleRegular24)
		return [UIFont systemFontOfSize:24];
	if (style == UGTableTextStyleRegular28)
		return [UIFont systemFontOfSize:28];
	if (style == UGTableTextStyleBold14)
		return [UIFont boldSystemFontOfSize:14];
	if (style == UGTableTextStyleBold15)
		return [UIFont boldSystemFontOfSize:15];
	if (style == UGTableTextStyleRegular16)
		return [UIFont systemFontOfSize:16];
	if (style == UGTableTextStyleBold15)
		return [UIFont boldSystemFontOfSize:15];
	return kindDefault;
}

static UIFont *UGTableScreenSubtitleDetailFont(void) {
	static UIFont *font = nil;
	if (!font)
		font = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil] detailTextLabel].font;
	return font;
}

static CGFloat UGTableScreenDetailLineHeight(UGTableTextStyle style) {
	UIFont *font = UGTableTextFont(style, [UIFont systemFontOfSize:13]);
	return (font ?: UGTableScreenSubtitleDetailFont()).lineHeight;
}

@implementation UGTableScreenController

- (instancetype)initWithBuilder:(UGTableScreenBuilder)builder style:(UGTableStyle)style {
	self = [super initWithStyle:style == UGTableStylePlain ? UITableViewStylePlain : UITableViewStyleGrouped];
	if (self) {
		self.tableBuildScreen = builder;
		self.tableStyle = style;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(rowImageSourceChanged:) name:UGTableRowImageSourceDidChangeNotification object:nil];
	UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(rowHeld:)];
	[self.tableView addGestureRecognizer:hold];
	[self measureGroupedInset];
	self.screen = [self buildCurrentScreen];
	self.tableView.userInteractionEnabled = !self.screen.busy;
	self.title = self.screen.title;
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	[self applyTableColours];
	if (self.screen.fidelity.separator == UGTableSeparatorNone)
		self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	[self updateBarItems];
	[self updateRefreshControl];
}

- (void)updateBarItems {
	[self updateTableHeader];
	[self updateTableFooter];
	[self updateBottomBar];

	NSMutableArray *left = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.screen.leftBarItems.count; index++) {
		UIBarButtonItem *item = [self barButtonForItem:self.screen.leftBarItems[index] tag:index selector:@selector(leftBarItemTapped:)];
		if (item)
			[left addObject:item];
	}
	if (left.count == 0 && self.screen.editable && self.screen.editableLeft)
		[left addObject:[self editBarItem]];
	self.navigationItem.leftBarButtonItems = left.count ? left : nil;

	NSMutableArray *right = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.screen.rightBarItems.count; index++) {
		UIBarButtonItem *item = [self barButtonForItem:self.screen.rightBarItems[index] tag:index selector:@selector(rightBarItemTapped:)];
		if (item)
			[right insertObject:item atIndex:0];
	}
	if (self.screen.closesWithDone)
		[right insertObject:[[UGTableKit environment] headerBarButtonItemWithTitle:[[UGTableKit environment] localizedDone] bold:YES target:self action:@selector(doneTapped)] atIndex:0];
	if (right.count == 0 && self.screen.editable && !self.screen.editableLeft)
		[right addObject:[self editBarItem]];
	self.navigationItem.rightBarButtonItems = right.count ? right : nil;
}

- (void)updateTableFooter {
	if (!self.screen.tableFooterSlotData) {
		self.tableFooterContainer = nil;
		self.tableFooterSlotShown = nil;
	} else {
		[self updateTableFooterSlot];
		return;
	}
	CGFloat height = self.screen.tableFooterHeight;
	UIView *footer = self.tableView.tableFooterView;
	if (UGTableScreenHidesTrailingSeparators(self.tableStyle, height)) {
		if (!footer || CGRectGetHeight(footer.frame) > 0) {
			footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 0)];
			footer.autoresizingMask = UIViewAutoresizingFlexibleWidth;
			self.tableView.tableFooterView = footer;
		}
		return;
	}
	switch (UGTableScreenFooterAction(height, footer != nil, footer ? CGRectGetHeight(footer.frame) : 0)) {
		case UGTableFooterActionRemove:
			self.tableView.tableFooterView = nil;
			return;
		case UGTableFooterActionKeep:
			return;
		case UGTableFooterActionReplace:
			break;
	}
	footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, height)];
	footer.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.tableView.tableFooterView = footer;
}

- (void)updateTableFooterSlot {
	id<UGTableSlotData> data = self.screen.tableFooterSlotData;
	CGFloat slotHeight = self.screen.tableFooterSlotHeight;
	CGFloat width = self.tableView.bounds.size.width;
	if (!self.tableFooterContainer || ![data isEqualToSlotData:self.tableFooterSlotShown]
			|| fabs(CGRectGetHeight(self.tableFooterContainer.frame) - slotHeight) >= 0.5f) {
		UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, slotHeight)];
		container.backgroundColor = [UIColor clearColor];
		container.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		UITableViewCell *slot = [self slotCellForData:data frame:CGRectMake(0, 0, width, slotHeight)];
		[container addSubview:slot];
		self.tableFooterContainer = container;
		self.tableFooterSlotShown = data;
	}
	if (self.tableView.tableFooterView != self.tableFooterContainer)
		self.tableView.tableFooterView = self.tableFooterContainer;
}

- (UIBarButtonItem *)barButtonForItem:(UGTableBarItem *)item tag:(NSInteger)tag selector:(SEL)selector {
	if (item.busy)
		return [self busyBarItem];
	if (item.hidden || !item.title || !item.action)
		return nil;
	UIBarButtonItem *button = [[UGTableKit environment] headerBarButtonItemWithTitle:item.title bold:item.bold target:self action:selector];
	button.customView.tag = tag;
	button.enabled = item.enabled;
	return button;
}

- (UIBarButtonItem *)busyBarItem {
	UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	[spinner startAnimating];
	return [[UIBarButtonItem alloc] initWithCustomView:spinner];
}

- (UIBarButtonItem *)editBarItem {
	BOOL editing = self.isEditing;
	UIBarButtonItem *item = [[UGTableKit environment] headerBarButtonItemWithTitle:(editing ? [[UGTableKit environment] localizedDone] : [[UGTableKit environment] localizedEdit])
											bold:editing target:self action:@selector(editToggled)];
	item.enabled = editing || !self.screen.editableDisabled;
	return item;
}

- (void)editToggled {
	[self setEditing:!self.isEditing animated:YES];
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	BOOL wasEditing = self.isEditing;
	[super setEditing:editing animated:animated];
	if (self.isViewLoaded)
		[self updateBarItems];
	if (UGTableScreenEditingChanged(wasEditing, editing) && self.isViewLoaded)
		[self refreshScreen];
	if (UGTableScreenEditingEnded(wasEditing, editing) && self.screen.editingEnded)
		self.screen.editingEnded();
}

- (void)updateRefreshControl {
	if (!self.screen.refreshAction) {
		self.refreshControl = nil;
		return;
	}
	if (!self.refreshControl) {
		UIRefreshControl *control = [[UIRefreshControl alloc] init];
		[control addTarget:self action:@selector(refreshPulled) forControlEvents:UIControlEventValueChanged];
		self.refreshControl = control;
	}
}

- (void)refreshPulled {
	if (self.screen.refreshAction)
		self.screen.refreshAction();
}

- (UIView *)searchHeaderWithWidth:(CGFloat)width {
	if (!self.tableSearchHeader) {
		self.tableSearchHeader = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 44)];
		self.tableSearchHeader.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		UISearchBar *bar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, width, 44)];
		bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		bar.autocapitalizationType = UITextAutocapitalizationTypeNone;
		bar.autocorrectionType = UITextAutocorrectionTypeNo;
		bar.delegate = self;
		self.tableSearchBar = bar;
		[self.tableSearchHeader addSubview:bar];
		self.tableSearchStatusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		self.tableSearchStatusLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		self.tableSearchStatusLabel.backgroundColor = [UIColor clearColor];
		self.tableSearchStatusLabel.textColor = [[UGTableKit environment] secondaryTextColour];
		self.tableSearchStatusLabel.font = [UIFont systemFontOfSize:13];
		self.tableSearchStatusLabel.textAlignment = NSTextAlignmentCenter;
		self.tableSearchStatusLabel.numberOfLines = 2;
		[self.tableSearchHeader addSubview:self.tableSearchStatusLabel];
	}
	NSString *status = self.screen.searchStatus;
	CGFloat statusHeight = status.length ? 32.0f : 0.0f;
	self.tableSearchBar.placeholder = self.screen.searchPlaceholder;
	self.tableSearchBar.frame = CGRectMake(0, 0, width, 44);
	self.tableSearchStatusLabel.text = status;
	self.tableSearchStatusLabel.frame = CGRectMake(8, 44, width - 16, statusHeight);
	self.tableSearchHeader.frame = CGRectMake(0, 0, width, 44 + statusHeight);
	return self.tableSearchHeader;
}

- (void)updateTableHeader {
	CGFloat width = self.tableView.bounds.size.width;
	if (width < 1)
		return;
	self.tableChromeWidth = width;
	UIView *lower = nil;
	if (!self.screen.searchChanged || self.screen.searchHidden) {
		self.tableSearchBar = nil;
		self.tableSearchHeader = nil;
		self.tableSearchStatusLabel = nil;
		lower = [[UGTableKit environment] groupedCommentViewWithText:self.screen.intro width:width];
	} else {
		lower = [self searchHeaderWithWidth:width];
	}

	[self updateSegmentedControl];
	UIView *header = lower;
	if (self.tableSegmentedControl && !self.screen.segmentedInTop && !self.screen.segmentedInBar) {
		if (!self.tableHeaderContainer)
			self.tableHeaderContainer = [[UIView alloc] init];
		UIView *container = self.tableHeaderContainer;
		container.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		CGFloat switchHeight = [self.tableSegmentedControl sizeThatFits:CGSizeZero].height;
		self.tableSegmentedControl.frame = CGRectMake(8, (44 - switchHeight) / 2, width - 16, switchHeight);
		self.tableSegmentedControl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		lower.frame = CGRectMake(0, 44, width, lower.frame.size.height);
		lower.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[container addSubview:self.tableSegmentedControl];
		[container addSubview:lower];
		container.frame = CGRectMake(0, 0, width, 44 + lower.frame.size.height);
		header = container;
	}
	if (self.screen.tableHeaderSlotData)
		header = [self tableHeaderWithSlotAbove:header width:width];
	CGFloat height = CGRectGetHeight(header.frame);
	if (self.tableView.tableHeaderView != header)
		self.tableView.tableHeaderView = header;
	else if (height != self.tableHeaderHeight) {
		self.tableView.tableHeaderView = nil;
		self.tableView.tableHeaderView = header;
	}
	self.tableHeaderHeight = height;
}

- (UIView *)tableHeaderWithSlotAbove:(UIView *)below width:(CGFloat)width {
	CGFloat slotHeight = self.screen.tableHeaderSlotHeight;
	CGFloat belowHeight = below ? CGRectGetHeight(below.frame) : 0;
	UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, slotHeight + belowHeight)];
	container.backgroundColor = [UIColor clearColor];
	container.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UITableViewCell *slot = [self slotCellForData:self.screen.tableHeaderSlotData frame:CGRectMake(0, 0, width, slotHeight)];
	[container addSubview:slot];
	if ([slot conformsToProtocol:@protocol(UGTablePhotoSource)])
		self.tablePhotoSourceView = [(id<UGTablePhotoSource>)slot photoSourceView];
	if (below) {
		below.frame = CGRectMake(0, slotHeight, width, belowHeight);
		below.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[container addSubview:below];
	}
	return container;
}

- (void)updateSegmentedControl {
	NSArray *titles = self.screen.segmentedTitles;
	if (!titles.count) {
		[self.tableSegmentedControl removeFromSuperview];
		self.tableSegmentedControl = nil;
		if (self.screen.segmentedInTop)
			self.navigationItem.titleView = nil;
		[self layoutSegmentedBar];
		return;
	}
	if (!self.tableSegmentedControl) {
		self.tableSegmentedControl = [[UGSegmentedSwitch alloc] initWithStyle:self.screen.segmentedStyle divided:self.screen.segmentedDivided];
		self.tableSegmentedControl.firesOnTouchDown = self.screen.segmentedTouchDown;
		[self.tableSegmentedControl addTarget:self action:@selector(segmentedChanged:) forControlEvents:UIControlEventValueChanged];
	}
	self.tableSegmentedControl.titles = titles;
	self.tableSegmentedControl.selectedSegmentIndex = self.screen.segmentedSelected;
	if (self.screen.segmentedInTop) {
		CGSize size = [self.tableSegmentedControl sizeThatFits:CGSizeZero];
		self.tableSegmentedControl.frame = CGRectMake(0, 0, size.width, size.height);
		self.navigationItem.titleView = self.tableSegmentedControl;
	}
	if (self.screen.segmentedInBar) {
		if (!self.tableSegmentedBar)
			[self buildSegmentedBar];
		self.tableSegmentedControl.inset = self.screen.segmentedBarInset;
		[self.tableSegmentedBar addSubview:self.tableSegmentedControl];
	}
	[self layoutSegmentedBar];
}

- (void)buildSegmentedBar {
	CGFloat height = UGSegmentedBarHeight(self.screen.segmentedStyle);
	self.tableSegmentedBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, height)];
	self.tableSegmentedBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.tableSegmentedBar.clipsToBounds = YES;
	switch (self.screen.segmentedBarBackground) {
		case UGSegmentedBarBackgroundPlate: {
			UIImage *plate = [[UIImage imageNamed:@"Footer.png"] stretchableImageWithLeftCapWidth:1 topCapHeight:0];
			self.tableSegmentedBar.backgroundColor = [UIColor colorWithPatternImage:plate];
			break;
		}
		case UGSegmentedBarBackgroundList:
			self.tableSegmentedBar.backgroundColor = [[UGTableKit environment] listBackgroundColour];
			break;
		case UGSegmentedBarBackgroundScope: {
			UIImageView *plate = [[UIImageView alloc] initWithFrame:self.tableSegmentedBar.bounds];
			plate.image = [UIImage imageNamed:@"SearchBarScopeBarBackground.png"];
			plate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
			[self.tableSegmentedBar addSubview:plate];
			break;
		}
	}
	if (self.screen.segmentedBarBackground != UGSegmentedBarBackgroundScope && !self.screen.segmentedAtBottom) {
		UIView *hairline = [[UIView alloc] initWithFrame:CGRectMake(0, height - 1, 0, 1)];
		hairline.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
		hairline.backgroundColor = [[UGTableKit environment] separatorColour];
		[self.tableSegmentedBar addSubview:hairline];
	}
}

- (void)layoutSegmentedBar {
	UIView *host = self.tableView.superview;
	if (!host)
		return;
	BOOL shown = self.screen.segmentedInBar && self.tableSegmentedControl &&
		self.screen.segmentedTitles.count > (NSUInteger)self.screen.segmentedShownAbove;
	BOOL wasShown = self.tableSegmentedBar.superview == host;
	if (!shown && !wasShown)
		return;
	CGFloat width = CGRectGetWidth(host.bounds);
	CGFloat barHeight = 0;
	CGFloat hostHeight = CGRectGetHeight(host.bounds);
	BOOL atBottom = self.screen.segmentedAtBottom;
	if (shown) {
		barHeight = UGSegmentedBarHeight(self.screen.segmentedStyle);
		[host addSubview:self.tableSegmentedBar];
		self.tableSegmentedBar.autoresizingMask = UIViewAutoresizingFlexibleWidth | (atBottom ? UIViewAutoresizingFlexibleTopMargin : 0);
		self.tableSegmentedBar.frame = CGRectMake(0, atBottom ? hostHeight - barHeight : 0, width, barHeight);
		self.tableSegmentedControl.frame = UGSegmentedControlFrame(self.screen.segmentedStyle, width);
	} else {
		[self.tableSegmentedBar removeFromSuperview];
	}
	self.tableView.frame = CGRectMake(0, atBottom ? 0 : barHeight, width, hostHeight - barHeight);
}

- (void)segmentedChanged:(UGSegmentedSwitch *)control {
	if (self.screen.segmentedAction)
		self.screen.segmentedAction(control.selectedSegmentIndex);
}

- (void)updateBottomBar {
	if (!self.screen.bottomButtonAction || self.screen.bottomButtonHidden) {
		[self.tableBottomBar removeFromSuperview];
		self.tableBottomBar = nil;
		self.tableBottomBarLine = nil;
		self.tableBottomButton = nil;
	} else {
		UGTableButtonKind kind = self.screen.bottomButtonDestructive ? UGTableButtonKindDestructive
			: self.screen.bottomButtonPositive ? UGTableButtonKindPositive : UGTableButtonKindNeutral;
		if (self.tableBottomButton && self.tableBottomButtonKind != kind) {
			[self.tableBottomButton removeFromSuperview];
			self.tableBottomButton = nil;
		}
		if (!self.tableBottomBar) {
			self.tableBottomBar = [[UIView alloc] initWithFrame:CGRectZero];
			self.tableBottomBar.backgroundColor = self.tableView.backgroundColor;
			self.tableBottomBarLine = [[UIView alloc] initWithFrame:CGRectZero];
			self.tableBottomBarLine.backgroundColor = [[UGTableKit environment] separatorColour];
			[self.tableBottomBar addSubview:self.tableBottomBarLine];
		}
		if (!self.tableBottomButton) {
			self.tableBottomButton = [[UGTableKit environment] actionButtonWithTitle:@"" kind:kind
				target:self action:@selector(bottomButtonTapped)];
			self.tableBottomButtonKind = kind;
			[self.tableBottomBar addSubview:self.tableBottomButton];
		}
		[self.tableBottomButton setTitle:self.screen.bottomButtonTitle forState:UIControlStateNormal];
		[[UGTableKit environment] setActionButton:self.tableBottomButton enabled:self.screen.bottomButtonEnabled];
	}
	[self layoutBottomBar];
}

- (void)layoutBottomBar {
	UIView *host = self.tableView.superview;
	if (!host)
		return;
	CGFloat inset = 0;
	if (self.tableBottomBar) {
		if (self.tableBottomBar.superview != host)
			[host addSubview:self.tableBottomBar];
		CGRect table = self.tableView.frame;
		CGFloat width = CGRectGetWidth(table);
		inset = kUGTableScreenBottomBarHeight;
		self.tableBottomBar.frame = CGRectMake(CGRectGetMinX(table), CGRectGetMaxY(table) - inset, width, inset);
		self.tableBottomBarLine.frame = CGRectMake(0, 0, width, 1.0f / [UIScreen mainScreen].scale);
		self.tableBottomButton.frame = CGRectMake(kUGTableScreenRowInset, 8, width - kUGTableScreenRowInset * 2, 44);
	}
	inset = MAX(inset, self.bottomOverlayHeight);
	if (self.tableView.contentInset.bottom != inset) {
		UIEdgeInsets insets = self.tableView.contentInset;
		insets.bottom = inset;
		self.tableView.contentInset = insets;
		UIEdgeInsets indicator = self.tableView.scrollIndicatorInsets;
		indicator.bottom = inset;
		self.tableView.scrollIndicatorInsets = indicator;
	}
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (self.tableView.bounds.size.width != self.tableChromeWidth)
		[self updateTableHeader];
	[self layoutTableEmptyState];
	[self layoutSegmentedBar];
	[self layoutBottomBar];
	if ([self measureGroupedInset] && self.screen)
		[self refreshScreen];
	[self rebuildOnWidthChangeIfNeeded];
}

- (void)rebuildOnWidthChangeIfNeeded {
	CGFloat width = self.tableView.bounds.size.width;
	if (!self.screen.rebuildsOnWidthChange || !UGTableScreenWidthChanged(width, self.laidOutWidth))
		return;
	self.laidOutWidth = width;
	[self refreshScreen];
}

- (BOOL)measureGroupedInset {
	CGFloat width = self.tableView.bounds.size.width;
	if (!UGTableScreenMeasuresGroupedInset(self.tableStyle, width, self.groupedInsetWidth))
		return NO;
	self.groupedInsetWidth = width;
	UITableView *probe = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, width, 44) style:UITableViewStyleGrouped];
	self.groupedInsetProbe = [[UGTableGroupedInsetProbe alloc] init];
	probe.dataSource = self.groupedInsetProbe;
	[probe reloadData];
	[probe layoutIfNeeded];
	CGFloat inset = -1;
	for (UITableViewCell *cell in probe.visibleCells) {
		inset = UGTableScreenGroupedInset(cell.frame.origin.x, cell.contentView.bounds.size.width, width);
		if (inset >= 0)
			break;
	}
	if (!UGTableScreenInsetChanged(inset, self.groupedInset))
		return NO;
	self.groupedInset = inset;
	return YES;
}

- (void)bottomButtonTapped {
	if (self.screen.bottomButtonAction)
		self.screen.bottomButtonAction();
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
	if (self.screen.searchChanged)
		self.screen.searchChanged(searchText);
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
	[searchBar resignFirstResponder];
	if (self.screen.searchSubmitted)
		self.screen.searchSubmitted();
}

- (void)leftBarItemTapped:(UIView *)sender {
	[self runBarItems:self.screen.leftBarItems atIndex:sender.tag];
}

- (void)rightBarItemTapped:(UIView *)sender {
	[self runBarItems:self.screen.rightBarItems atIndex:sender.tag];
}

- (void)runBarItems:(NSArray *)items atIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)items.count)
		return;
	UGTableBarItem *item = items[index];
	if (item.action)
		item.action();
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (!UGTableScreenIsEmbedded(self))
		[[UGTableKit environment] styleNavigationBar:self.navigationController.navigationBar];
	if (UGTableScreenReloadsOnAppear(self.screen))
		[self replaceScreen:[self buildCurrentScreen]];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[self focusRequestedField];
	if (!self.screen.revealsChecked || self.rowRevealedChecked)
		return;
	self.rowRevealedChecked = YES;
	for (NSUInteger section = 0; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			if (((UGTableRow *)rows[index]).checked) {
				NSIndexPath *path = [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
				[self.tableView scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
				return;
			}
		}
	}
}

- (UGTableScreen *)buildCurrentScreen {
	UGTableScreen *screen = self.tableBuildScreen();
	screen.owner = self;
	return screen;
}

- (CGRect)rectForRowWithIdentifier:(NSString *)identifier {
	NSInteger section = 0;
	for (UGTableSection *candidate in self.screen.sections) {
		NSInteger row = 0;
		for (UGTableRow *item in candidate.rows) {
			if ([item.identifier isEqualToString:identifier])
				return [self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
			row++;
		}
		section++;
	}
	return CGRectZero;
}

- (CGRect)windowRectForBottomButton {
	if (!self.tableBottomButton)
		return CGRectZero;
	return [self.tableBottomButton convertRect:self.tableBottomButton.bounds toView:nil];
}

- (CGRect)windowRectForRightBarItemAtIndex:(NSInteger)index {
	for (UIBarButtonItem *item in self.navigationItem.rightBarButtonItems) {
		UIView *view = item.customView;
		if (view && view.tag == index)
			return [view convertRect:view.bounds toView:nil];
	}
	return CGRectZero;
}

- (void)refreshScreen {
	[self reloadWithScreen:[self buildCurrentScreen]];
	if (self.tablePhotoViewer.presented)
		[self.tablePhotoViewer updateWithData:self.screen.photoViewerData];
}

- (void)presentPhotoViewer {
	UGPhotoViewerData *data = self.screen.photoViewerData;
	if (!data || data.hidden)
		return;
	UIView *host = self.navigationController.view ?: self.view;
	if (!self.tablePhotoViewer)
		self.tablePhotoViewer = [UGPhotoViewer viewerWithData:data];
	else
		[self.tablePhotoViewer updateWithData:data];
	[self.tablePhotoViewer presentFromView:self.tablePhotoSourceView inView:host];
}

- (void)updateEmptyState {
	BOOL hasRows = NO;
	BOOL loading = NO;
	for (UGTableSection *section in self.screen.sections) {
		if (section.rows.count)
			hasRows = YES;
		if (section.loading)
			loading = YES;
	}
	if (UGTableScreenShowsLoadFailure(self.screen.loadFailed, hasRows, loading)) {
		self.tableView.scrollEnabled = NO;
		UIView *failure = [[UGTableKit environment] failureViewWithText:self.screen.loadFailedText retry:self.screen.loadRetryAction];
		failure.frame = self.tableView.bounds;
		failure.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		self.tableView.backgroundView = failure;
		return;
	}
	BOOL showsEmpty = self.screen.emptyTitle.length != 0;
	for (UGTableSection *section in self.screen.sections) {
		if (section.rows.count || section.loading)
			showsEmpty = NO;
	}
	NSString *status = showsEmpty ? nil : [self centredStatusText];
	self.tableView.scrollEnabled = !(showsEmpty || status.length);
	if (!showsEmpty && !status.length) {
		self.tableView.backgroundView = nil;
		return;
	}
	if (!self.tableEmptyView) {
		UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
		view.backgroundColor = [UIColor clearColor];
		UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
		imageView.tag = 704;
		[view addSubview:imageView];
		UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		titleLabel.tag = 701;
		titleLabel.backgroundColor = [UIColor clearColor];
		titleLabel.textAlignment = NSTextAlignmentCenter;
		titleLabel.numberOfLines = 0;
		titleLabel.font = [UIFont boldSystemFontOfSize:17];
		titleLabel.textColor = [UIColor colorWithRed:0x80 / 255.0f green:0x88 / 255.0f blue:0x95 / 255.0f alpha:1.0f];
		[view addSubview:titleLabel];
		UILabel *textLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		textLabel.tag = 702;
		textLabel.backgroundColor = [UIColor clearColor];
		textLabel.textAlignment = NSTextAlignmentCenter;
		textLabel.numberOfLines = 0;
		textLabel.font = [UIFont systemFontOfSize:14];
		textLabel.textColor = [[UGTableKit environment] secondaryTextColour];
		[view addSubview:textLabel];
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.tag = 703;
		button.titleLabel.font = [UIFont boldSystemFontOfSize:15];
		[button setTitleColor:[UIColor colorWithRed:0x33 / 255.0f green:0x7a / 255.0f blue:0xcc / 255.0f alpha:1.0f]
					 forState:UIControlStateNormal];
		[button addTarget:self action:@selector(emptyButtonTapped) forControlEvents:UIControlEventTouchUpInside];
		[view addSubview:button];
		self.tableEmptyView = view;
	}
	UILabel *titleLabel = (UILabel *)[self.tableEmptyView viewWithTag:701];
	UILabel *textLabel = (UILabel *)[self.tableEmptyView viewWithTag:702];
	UIButton *button = (UIButton *)[self.tableEmptyView viewWithTag:703];
	UIImageView *imageView = (UIImageView *)[self.tableEmptyView viewWithTag:704];
	imageView.image = showsEmpty ? self.screen.emptyImage : nil;
	titleLabel.text = showsEmpty ? self.screen.emptyTitle : @"";
	textLabel.text = showsEmpty ? (self.screen.emptyText ?: @"") : status;
	[button setTitle:(self.screen.emptyButtonTitle ?: @"") forState:UIControlStateNormal];
	button.hidden = !showsEmpty || !self.screen.emptyButtonTitle.length;
	self.tableView.backgroundView = self.tableEmptyView;
	[self layoutTableEmptyState];
}

- (void)layoutTableEmptyState {
	if (!self.tableEmptyView || self.tableView.backgroundView != self.tableEmptyView)
		return;
	UILabel *titleLabel = (UILabel *)[self.tableEmptyView viewWithTag:701];
	UILabel *textLabel = (UILabel *)[self.tableEmptyView viewWithTag:702];
	UIButton *button = (UIButton *)[self.tableEmptyView viewWithTag:703];
	UIImageView *imageView = (UIImageView *)[self.tableEmptyView viewWithTag:704];
	CGRect bounds = self.tableView.bounds;
	CGFloat inset = 32.0f;
	CGFloat textWidth = bounds.size.width - inset * 2;
	CGSize imageSize = imageView.image ? imageView.image.size : CGSizeZero;
	CGSize titleSize = titleLabel.text.length ? [titleLabel sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)] : CGSizeZero;
	CGSize textSize = textLabel.text.length ? [textLabel sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)] : CGSizeZero;
	CGFloat imageGap = imageSize.height > 0.0f ? 12.0f : 0.0f;
	CGFloat gap = titleLabel.text.length && textLabel.text.length ? 8.0f : 0.0f;
	CGFloat buttonHeight = button.hidden ? 0.0f : 52.0f;
	CGFloat total = imageSize.height + imageGap + titleSize.height + gap + textSize.height + buttonHeight;
	CGFloat top = floor((bounds.size.height - total) / 2.0f) - (imageSize.height > 0.0f ? 18.0f : 40.0f);
	if (top < 0.0f)
		top = 0.0f;
	self.tableEmptyView.frame = bounds;
	imageView.frame = CGRectMake(floor((bounds.size.width - imageSize.width) / 2.0f), top, imageSize.width, imageSize.height);
	CGFloat titleTop = top + imageSize.height + imageGap;
	titleLabel.frame = CGRectMake(inset, titleTop, textWidth, titleSize.height);
	textLabel.frame = CGRectMake(inset, titleTop + titleSize.height + gap, textWidth, textSize.height);
	button.frame = CGRectMake(inset, titleTop + titleSize.height + gap + textSize.height, textWidth, 44.0f);
}

- (void)emptyButtonTapped {
	if (self.screen.emptyButtonAction)
		self.screen.emptyButtonAction();
}

- (void)focusSearchField {
	[self.tableSearchBar becomeFirstResponder];
}

- (void)setSearchText:(NSString *)text {
	self.tableSearchBar.text = text;
}

- (void)screen:(UGTableScreen *)screen requestFinishedWithPolicy:(UGTableRequestPolicy)policy errorText:(NSString *)errorText {
	if (policy & UGTableRequestPolicyReload)
		[self refreshScreen];
	if (policy & UGTableRequestPolicyAlert)
		[[UGTableKit environment] presentErrorText:errorText];
	if (policy & UGTableRequestPolicyToast)
		[[UGTableKit environment] presentToastText:errorText inView:self.navigationController.view];
	if (policy & UGTableRequestPolicyPop)
		[self.navigationController popViewControllerAnimated:YES];
}

- (void)screen:(UGTableScreen *)screen presentResultWithTitle:(NSString *)title message:(NSString *)message {
	[[UGTableKit environment] presentAlertTitle:title text:message];
}

- (void)screen:(UGTableScreen *)screen confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
	[[UGTableKit environment] presentConfirmWithTitle:title message:message button:button fromRect:self.selectedRowRect inView:self.tableView perform:perform];
}

- (void)screen:(UGTableScreen *)screen promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	[[UGTableKit environment] presentPromptWithTitle:title message:message placeholder:placeholder keyboard:keyboard initial:initial button:button perform:perform];
}

- (void)screen:(UGTableScreen *)screen openURL:(NSString *)url {
	NSURL *target = [NSURL URLWithString:url];
	NSCAssert(target, @"a row opens a URL that parses, got '%@'", url);
	[[UIApplication sharedApplication] openURL:target];
}

- (void)screen:(UGTableScreen *)screen pushController:(UIViewController *)controller {
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)replaceScreen:(UGTableScreen *)screen {
	self.screen = screen;
	self.tableView.userInteractionEnabled = !screen.busy;
	self.rowCopiedIdentifier = nil;
	self.tableRequestingMore = NO;
	self.title = screen.title;
	[self updateBarItems];
	[self updateRefreshControl];
	[self.refreshControl endRefreshing];
	if (self.isViewLoaded)
		[self.tableView reloadData];
}

- (void)doneTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)reloadWithScreen:(UGTableScreen *)screen {
	if (self.isViewLoaded)
		[self adoptEditedTextInScreen:screen];
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	BOOL diffed = self.isViewLoaded && !UGTableScreenRichFootersChanged(self.screen, screen)
		&& UGTableScreenRowChanges(self.screen, screen, &removed, &inserted, &changed)
		&& UGTableScreenFootersInPlace(self.screen, screen, self.tableStyle);
	NSIndexSet *footers = diffed ? UGTableScreenFooterChanges(self.screen, screen) : nil;
	NSString *copiedIdentifier = self.rowCopiedIdentifier;
	self.screen = screen;
	self.tableView.userInteractionEnabled = !screen.busy;
	self.rowCopiedIdentifier = nil;
	self.tableRequestingMore = NO;
	self.title = screen.title;
	if (!self.isViewLoaded)
		return;
	[self updateBarItems];
	[self updateEmptyState];
	[self updateRefreshControl];
	[self.refreshControl endRefreshing];
	if (!diffed) {
		[self.tableView reloadData];
		return;
	}
	[self.tableView beginUpdates];
	[self.tableView deleteRowsAtIndexPaths:removed withRowAnimation:UITableViewRowAnimationAutomatic];
	[self.tableView insertRowsAtIndexPaths:inserted withRowAnimation:UITableViewRowAnimationAutomatic];
	[footers enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
		[self updateFooterAtSection:(NSInteger)index];
	}];
	[self.tableView endUpdates];
	NSMutableArray *paths = [changed mutableCopy];
	NSIndexPath *copied = copiedIdentifier ? UGTableScreenIndexPathForIdentifier(self.screen, copiedIdentifier) : nil;
	if (copied && ![paths containsObject:copied])
		[paths addObject:copied];
	if (paths.count)
		[self.tableView reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];
}

- (void)updateFooterAtSection:(NSInteger)section {
	UIView *footer = [self.tableView footerViewForSection:section];
	if (!footer)
		return;
	UGTableSection *own = [self sectionAtIndex:section];
	[[UGTableKit environment] setGroupedCommentText:own.effectiveFooter tone:UGTableScreenFooterTone(own.footerPositive, own.footerNegative) inView:footer];
}

- (void)applyTableColours {
	self.tableView.backgroundColor = UGTableScreenBackgroundColour(self.screen,
		[[UGTableKit environment] tableColourForRole:UGTableColourRoleBackground style:self.tableStyle]);
	if (self.tableStyle == UGTableStylePlain)
		self.tableView.separatorColor = [[UGTableKit environment] tableColourForRole:UGTableColourRoleSeparator style:self.tableStyle];
	else if (UGTableScreenUsesGroupedSeparator(self.screen))
		self.tableView.separatorColor = [[UGTableKit environment] tableColourForRole:UGTableColourRoleGroupedSeparator style:self.tableStyle];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)rowImageSourceChanged:(NSNotification *)notification {
	NSMutableArray *paths = [NSMutableArray array];
	for (NSUInteger section = 0; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			UGTableRow *row = rows[index];
			if (row.imageSource && row.imageSource == notification.object)
				[paths addObject:[NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section]];
		}
	}
	if (paths.count)
		[self.tableView reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];
}

- (UGTableSection *)sectionAtIndex:(NSInteger)index {
	return self.screen.sections[(NSUInteger)index];
}

- (UGTableRow *)rowAtIndexPath:(NSIndexPath *)indexPath {
	return UGTableScreenRowAtIndexPath(self.screen, indexPath);
}

- (void)rowHeld:(UILongPressGestureRecognizer *)recogniser {
	if (recogniser.state != UIGestureRecognizerStateBegan)
		return;
	NSIndexPath *indexPath = [self.tableView indexPathForRowAtPoint:[recogniser locationInView:self.tableView]];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.longPressAction)
		row.longPressAction();
}

- (NSString *)detailForRow:(UGTableRow *)row {
	return UGTableScreenDetailText(row.copyable, row.identifier, self.rowCopiedIdentifier, self.screen.copiedText, row.detail);
}

- (UIColor *)titleColourForTone:(UGTableRowTone)tone {
	if (tone == UGTableRowTonePrimary)
		return [[UGTableKit environment] primaryTextColour];
	if (tone == UGTableRowToneMuted)
		return [[UGTableKit environment] secondaryTextColour];
	if (tone == UGTableRowToneAccent)
		return [[UGTableKit environment] groupedActionColour];
	if (tone == UGTableRowToneInfo)
		return [[UGTableKit environment] groupedInfoColour];
	if (tone == UGTableRowToneDestructive)
		return [[UGTableKit environment] groupedDestructiveColour];
	if (tone == UGTableRowToneDisabled)
		return [[UGTableKit environment] groupedDisabledColour];
	return [[UGTableKit environment] groupedTitleColour];
}

- (UIColor *)subtitleDetailColourForTone:(UGTableRowTone)tone {
	if (tone == UGTableRowToneDestructive)
		return [[UGTableKit environment] groupedDestructiveColour];
	if (tone == UGTableRowToneDisabled)
		return [[UGTableKit environment] groupedDisabledColour];
	return [[UGTableKit environment] secondaryTextColour];
}

- (UIColor *)detailColourForTone:(UGTableRowTone)tone {
	return tone == UGTableRowToneMuted ? [[UGTableKit environment] secondaryTextColour] : [[UGTableKit environment] cellDetailColour];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return (NSInteger)self.screen.sections.count;
}

- (NSArray *)sectionIndexTitlesForTableView:(UITableView *)tableView {
	return self.screen.sectionIndexTitles;
}

- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index {
	if ([title isEqualToString:UITableViewIndexSearch]) {
		[tableView scrollRectToVisible:tableView.tableHeaderView.frame animated:NO];
		return -1;
	}
	return UGTableScreenSectionIndexForTitle(self.screen, title);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (NSInteger)[self sectionAtIndex:section].rows.count;
}

- (CGFloat)untitledHeaderHeightForSection:(NSInteger)section {
	NSNumber *own = [self sectionAtIndex:section].untitledHeaderHeight;
	return own ? own.doubleValue : self.screen.fidelity.untitledHeaderHeight;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return [self sectionAtIndex:section].header;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	UGTableSection *own = [self sectionAtIndex:section];
	CGFloat gap = self.isEditing ? own.editingHeaderGap : 0;
	if (self.tableStyle == UGTableStylePlain) {
		if (own.headerSlotData)
			return own.headerSlotHeight + gap;
		return (own.header.length ? tableView.sectionHeaderHeight : 0) + gap;
	}
	CGFloat height = UGTableScreenHeaderHeight(own.header, [self untitledHeaderHeightForSection:section]) + own.headerSlotHeight;
	return (height == UGTableFidelityUIKit ? tableView.sectionHeaderHeight : height) + gap;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	UGTableSection *own = [self sectionAtIndex:section];
	CGFloat width = tableView.bounds.size.width;
	if (self.tableStyle == UGTableStylePlain)
		return own.headerSlotData ? [self slotCellForData:own.headerSlotData frame:CGRectMake(0, 0, width, own.headerSlotHeight)] : nil;
	if (!own.header.length && [self untitledHeaderHeightForSection:section] == UGTableFidelityUIKit)
		return nil;
	UIView *header = [[UGTableKit environment] groupedHeaderViewWithTitle:own.header width:width];
	if (!own.headerSlotData)
		return header;
	if (!header)
		header = [[UIView alloc] init];
	CGFloat titleHeight = UGTableScreenHeaderHeight(own.header, [self untitledHeaderHeightForSection:section]);
	UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, titleHeight + own.headerSlotHeight)];
	container.backgroundColor = [UIColor clearColor];
	header.frame = CGRectMake(0, 0, width, titleHeight);
	header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[container addSubview:header];
	[container addSubview:[self slotCellForData:own.headerSlotData frame:CGRectMake(0, titleHeight, width, own.headerSlotHeight)]];
	return container;
}

- (UITableViewCell *)slotCellForData:(id<UGTableSlotData>)data frame:(CGRect)frame {
	UITableViewCell *slot = [[[data slotCellClass] alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
	[(id<UGTableSlotCell>)slot configureWithSlotData:data];
	slot.frame = frame;
	slot.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	return slot;
}

- (CGFloat)untitledFooterHeightForSection:(NSInteger)section {
	NSNumber *own = [self sectionAtIndex:section].untitledFooterHeight;
	return own ? own.doubleValue : self.screen.fidelity.untitledFooterHeight;
}

- (NSString *)centredStatusText {
	if (self.tableStyle != UGTableStylePlain)
		return nil;
	for (UGTableSection *section in self.screen.sections) {
		if (section.rows.count)
			return nil;
	}
	for (UGTableSection *section in self.screen.sections) {
		NSString *status = [section statusText];
		if (status.length)
			return status;
	}
	return nil;
}

- (NSString *)footerTextForSection:(NSInteger)section {
	if ([self centredStatusText].length)
		return nil;
	return [self sectionAtIndex:section].effectiveFooter;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	return [self footerTextForSection:section];
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	UGTableSection *own = [self sectionAtIndex:section];
	if (own.richFooter.length)
		return [[UGTableKit environment] richFooterHeightForText:own.richFooter width:tableView.bounds.size.width];
	NSString *footer = [self footerTextForSection:section];
	if (self.tableStyle == UGTableStylePlain)
		return footer.length ? tableView.sectionFooterHeight : 0;
	CGFloat measured = [[UGTableKit environment] groupedCommentHeightForText:footer width:tableView.bounds.size.width];
	CGFloat height = UGTableScreenFooterHeight(footer, measured, [self untitledFooterHeightForSection:section]);
	return height == UGTableFidelityUIKit ? tableView.sectionFooterHeight : height;
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	UGTableSection *own = [self sectionAtIndex:section];
	if (own.richFooter.length)
		return [[UGTableKit environment] richFooterViewWithText:own.richFooter width:tableView.bounds.size.width link:own.richFooterLink];
	if (self.tableStyle == UGTableStylePlain)
		return nil;
	if (!own.effectiveFooter.length && [self untitledFooterHeightForSection:section] == UGTableFidelityUIKit)
		return nil;
	return [[UGTableKit environment] groupedCommentViewWithText:own.effectiveFooter
												  width:tableView.bounds.size.width
												  tone:UGTableScreenFooterTone(own.footerPositive, own.footerNegative)];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.kind == UGTableRowKindComponent)
		return row.componentHeight;
	if (row.kind == UGTableRowKindText && row.multilineText)
		return kUGTableScreenMultilineTextHeight;
	CGFloat detailLineHeight = row.detailLines > 1 ? UGTableScreenDetailLineHeight(row.detailStyle) : 0;
	if (row.multilineText)
		return [self textAreaHeightForRow:row tableView:tableView];
	if (row.imageSource)
		return UGTableScreenDetailRowHeight([row.imageSource rowImageHeight], row.detailLines, detailLineHeight);
	CGFloat height = UGTableScreenRowHeight(row.kind, [[UGTableKit environment] actionRowHeight], self.screen.fidelity.rowHeight);
	return UGTableScreenDetailRowHeight(height == UGTableFidelityUIKit ? tableView.rowHeight : height, row.detailLines, detailLineHeight);
}

- (UITableViewCell *)componentCellForRow:(UGTableRow *)row tableView:(UITableView *)tableView {
	Class cellClass = [row.componentData slotCellClass];
	NSString *reuse = NSStringFromClass(cellClass);
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[cellClass alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuse];
	}
	cell.selectionStyle = row.action ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
	[(id<UGTableSlotCell>)cell configureWithSlotData:row.componentData];
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.kind == UGTableRowKindComponent)
		return [self componentCellForRow:row tableView:tableView];
	BOOL avatared = row.imageSource != nil;
	BOOL subtitled = UGTableScreenIsSubtitled(row.kind, avatared);
	NSString *reuse = UGTableScreenReuseIdentifier(subtitled, avatared, row.titleStyle, row.detailStyle);
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[UITableViewCell alloc] initWithStyle:subtitled ? UITableViewCellStyleSubtitle : UITableViewCellStyleValue1
									  reuseIdentifier:reuse];
		if (subtitled) {
			UIFont *titleFont = UGTableTextFont(row.titleStyle, avatared ? [UIFont systemFontOfSize:17] : [UIFont boldSystemFontOfSize:16]);
			if (titleFont)
				cell.textLabel.font = titleFont;
			UIFont *detailFont = UGTableTextFont(row.detailStyle, [UIFont systemFontOfSize:13]);
			if (detailFont)
				cell.detailTextLabel.font = detailFont;
		}
	}
	[[UGTableKit environment] removeActionButtonFromCell:cell];
	for (UIView *view in [cell.contentView.subviews copy]) {
		if ([view isKindOfClass:[UITextField class]] || [view isKindOfClass:[UITextView class]] ||
			view.tag == kUGTableScreenPrefixTag || view.tag == kUGTableScreenColumnTag ||
			view.tag == kUGTableScreenMultilineTag || view.tag == kUGTableScreenPlaceholderTag)
			[view removeFromSuperview];
	}
	if ([cell.accessoryView isKindOfClass:[UITextField class]])
		cell.accessoryView = nil;
	[[UGTableKit environment] styleCell:cell];
	if (self.screen.background) {
		cell.backgroundColor = self.screen.background;
		cell.contentView.backgroundColor = self.screen.background;
	}
	if (UGTableRowIsPlate(row.kind)) {
		UGTableButtonKind plate = row.kind == UGTableRowKindDestructiveAction ? UGTableButtonKindDestructive : UGTableButtonKindNeutral;
		UIButton *button = [[UGTableKit environment] actionButtonInCell:cell title:row.title kind:plate target:self action:@selector(plateTapped:)];
		[[UGTableKit environment] setActionButton:button enabled:row.enabled];
		return cell;
	}

	cell.textLabel.text = row.title;
	if (UGTableScreenAlignsTextLeading(self.screen, row.kind))
		cell.textLabel.textAlignment = [[UGTableKit environment] leadingTextAlignment];
	if (row.centeredText)
		cell.textLabel.textAlignment = NSTextAlignmentCenter;
	cell.textLabel.numberOfLines = row.titleLines;
	cell.detailTextLabel.text = row.busy ? nil : [self detailForRow:row];
	if (subtitled)
		cell.detailTextLabel.numberOfLines = row.detailLines;
	cell.textLabel.textColor = (row.action || row.kind == UGTableRowKindChoice) && !row.enabled
		? [[UGTableKit environment] groupedDisabledColour]
		: [self titleColourForTone:row.tone];
	cell.detailTextLabel.textColor = subtitled ? [self subtitleDetailColourForTone:row.detailTone] : [self detailColourForTone:row.tone];
	if (UGTableScreenHighlightsLinkWhite(self.screen, row.kind))
		cell.textLabel.highlightedTextColor = [UIColor whiteColor];
	cell.selectionStyle = UGTableScreenSelectionForRow(row) == UGTableScreenSelectionNone
		? UITableViewCellSelectionStyleNone
		: UITableViewCellSelectionStyleBlue;
	if (row.checked)
		cell.accessoryType = UITableViewCellAccessoryCheckmark;
	else if (row.accessoryAction)
		cell.accessoryType = UITableViewCellAccessoryDetailDisclosureButton;
	else
		cell.accessoryType = UGTableRowHasDisclosure(row.kind) || row.disclosed ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone;
	cell.accessoryView = nil;
	if (row.trailingText.length) {
		UILabel *trailing = [[UILabel alloc] initWithFrame:CGRectZero];
		trailing.backgroundColor = [UIColor clearColor];
		trailing.font = [UIFont systemFontOfSize:14];
		trailing.textColor = [[UGTableKit environment] secondaryTextColour];
		trailing.text = row.trailingText;
		[trailing sizeToFit];
		cell.accessoryView = trailing;
	} else if (row.dismissAction) {
		cell.accessoryView = [self dismissAccessoryButton];
	} else if (row.unreadBadge > 0 && !row.checked) {
		cell.accessoryView = [[UGTableKit environment] unreadBadgeWithCount:row.unreadBadge];
	}
	if (row.busy) {
		UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
		[spinner startAnimating];
		cell.accessoryView = spinner;
	}
	cell.imageView.image = row.kind == UGTableRowKindImage ? row.image : nil;
	if (avatared) {
		cell.imageView.contentMode = UGTableRowImageContentModeFor(row.imageSource);
		cell.imageView.clipsToBounds = YES;
		cell.imageView.layer.cornerRadius = [row.imageSource rowImageCornerRadius];
		cell.imageView.image = [row.imageSource rowImageForTitle:row.title];
	}
	if (row.kind == UGTableRowKindSwitch) {
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.on = row.on;
		toggle.enabled = !row.disabled;
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
	}
	if (row.markerAction) {
		UIButton *marker = [UIButton buttonWithType:UIButtonTypeCustom];
		marker.frame = CGRectMake(0, 0, kUGTableScreenMarkerSize, kUGTableScreenMarkerSize);
		marker.exclusiveTouch = YES;
		marker.adjustsImageWhenHighlighted = NO;
		[marker setImage:[UIImage imageNamed:@"ListCheck.png"] forState:UIControlStateNormal];
		marker.alpha = row.marked ? 1.0f : kUGTableScreenMarkerUnmarkedAlpha;
		[marker addTarget:self action:@selector(markerTapped:) forControlEvents:UIControlEventTouchUpInside];
		cell.accessoryView = marker;
	}
	if (row.kind == UGTableRowKindText && row.multilineText) {
		[self addMultilineTextToCell:cell row:row];
		return cell;
	}
	if (row.kind == UGTableRowKindText) {
		UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, kUGTableScreenTextFieldWidth, 31)];
		field.text = row.textValue;
		field.placeholder = row.placeholder;
		field.secureTextEntry = row.secureText;
		field.keyboardType = row.numericText ? UIKeyboardTypeNumberPad : (row.emailText ? UIKeyboardTypeEmailAddress : UIKeyboardTypeDefault);
		field.returnKeyType = row.returnsToNext ? UIReturnKeyNext : UIReturnKeyDone;
		field.font = UGTableTextFont(row.textFieldStyle, nil) ?: [UIFont systemFontOfSize:17];
		field.textColor = [self titleColourForTone:row.tone];
		field.delegate = self;
		field.enabled = !row.disabled;
		if (row.emailText || row.secureText || row.exactText || row.textSanitizer != UGTableTextSanitizerNone) {
			field.autocapitalizationType = UITextAutocapitalizationTypeNone;
			field.autocorrectionType = UITextAutocorrectionTypeNo;
		}
		if (row.overridesCapitalization)
			field.autocapitalizationType = UGTableScreenAutocapitalization(row.textCapitalization);
		[field addTarget:self action:@selector(textFieldChanged:) forControlEvents:UIControlEventEditingChanged];
		if (row.fillsRow) {
			CGFloat rowHeight = [self tableView:tableView heightForRowAtIndexPath:indexPath];
			CGFloat fieldX = kUGTableScreenRowInset;
			if (row.textPrefix.length) {
				UILabel *prefix = [[UILabel alloc] init];
				prefix.tag = kUGTableScreenPrefixTag;
				prefix.text = row.textPrefix;
				prefix.font = field.font;
				prefix.textColor = [[UGTableKit environment] secondaryTextColour];
				prefix.backgroundColor = [UIColor clearColor];
				[prefix sizeToFit];
				prefix.frame = CGRectMake(kUGTableScreenRowInset, floor((rowHeight - prefix.frame.size.height) / 2),
										  prefix.frame.size.width, prefix.frame.size.height);
				[cell.contentView addSubview:prefix];
				fieldX = CGRectGetMaxX(prefix.frame);
			}
			CGFloat trailing = row.markerAction ? kUGTableScreenMarkerSpace : kUGTableScreenRowInset;
			field.frame = CGRectMake(fieldX, floor((rowHeight - 22) / 2), tableView.bounds.size.width - fieldX - trailing, 22);
			field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
			field.clearButtonMode = UITextFieldViewModeWhileEditing;
			[cell.contentView addSubview:field];
		} else if (row.titleColumn) {
			[self addTitleColumnToCell:cell row:row field:field tableView:tableView];
		} else {
			field.textAlignment = NSTextAlignmentRight;
			cell.accessoryView = field;
		}
	}
	return cell;
}

- (CGFloat)textAreaHeightForRow:(UGTableRow *)row tableView:(UITableView *)tableView {
	CGFloat padding = kUGTableScreenTextAreaPadding;
	CGFloat textWidth = tableView.bounds.size.width - 2 * kUGTableScreenRowInset;
	CGSize fitted = [(row.textValue ?: @"") sizeWithFont:[UIFont systemFontOfSize:17] constrainedToSize:CGSizeMake(textWidth, CGFLOAT_MAX) lineBreakMode:NSLineBreakByWordWrapping];
	return UGTableScreenTextAreaHeight(ceil(fitted.height) + 2 * padding, kUGTableScreenTextAreaMinHeight, kUGTableScreenTextAreaMaxHeight);
}

- (void)addTextAreaToCell:(UITableViewCell *)cell row:(UGTableRow *)row tableView:(UITableView *)tableView {
	CGFloat padding = kUGTableScreenTextAreaPadding;
	CGFloat width = tableView.bounds.size.width - 2 * kUGTableScreenRowInset + 2 * padding;
	UITextView *area = [[UITextView alloc] initWithFrame:CGRectMake(kUGTableScreenRowInset - padding, 0, width, [self textAreaHeightForRow:row tableView:tableView])];
	area.font = [UIFont systemFontOfSize:17];
	area.text = row.textValue;
	area.textColor = [self titleColourForTone:row.tone];
	area.backgroundColor = [UIColor clearColor];
	area.delegate = self;
	area.editable = !row.disabled;
	area.returnKeyType = row.returnsToNext ? UIReturnKeyNext : UIReturnKeyDefault;
	if (row.emailText || row.secureText || row.exactText || row.textSanitizer != UGTableTextSanitizerNone) {
		area.autocapitalizationType = UITextAutocapitalizationTypeNone;
		area.autocorrectionType = UITextAutocorrectionTypeNo;
	}
	area.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	if (row.placeholder.length) {
		UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(padding, padding, width - 2 * padding, 22)];
		hint.tag = kUGTableScreenTextAreaHintTag;
		hint.text = row.placeholder;
		hint.font = area.font;
		hint.textColor = [[UGTableKit environment] secondaryTextColour];
		hint.backgroundColor = [UIColor clearColor];
		hint.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		hint.hidden = row.textValue.length > 0;
		[area addSubview:hint];
	}
	[cell.contentView addSubview:area];
}

- (void)addTitleColumnToCell:(UITableViewCell *)cell row:(UGTableRow *)row field:(UITextField *)field tableView:(UITableView *)tableView {
	cell.textLabel.text = nil;
	CGFloat indent = row.removeControl && row.removeAction ? kUGTableScreenRemoveIndent : 0;

	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(4 + indent, 13, 62, 16)];
	label.tag = kUGTableScreenColumnTag;
	label.text = row.title;
	label.textAlignment = NSTextAlignmentRight;
	label.font = [UIFont boldSystemFontOfSize:13];
	label.textColor = [UIColor colorWithRed:0x5d / 255.0f green:0x70 / 255.0f blue:0x8f / 255.0f alpha:1.0f];
	label.backgroundColor = [UIColor clearColor];
	[cell.contentView addSubview:label];

	UIView *separator = [[UIView alloc] initWithFrame:CGRectMake(72 + indent, 0, 1, cell.contentView.bounds.size.height)];
	separator.tag = kUGTableScreenColumnTag;
	separator.autoresizingMask = UIViewAutoresizingFlexibleHeight;
	separator.backgroundColor = [[UGTableKit environment] separatorColour];
	[cell.contentView addSubview:separator];

	field.font = [UIFont boldSystemFontOfSize:15];
	field.frame = CGRectMake(78 + indent, 11, tableView.bounds.size.width - 80 - indent, 20);
	field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[cell.contentView addSubview:field];

	if (row.removeControl && row.removeAction) {
		UIButton *minus = [UIButton buttonWithType:UIButtonTypeCustom];
		minus.tag = kUGTableScreenColumnTag;
		minus.frame = CGRectMake(7, 6, 30, 30);
		minus.exclusiveTouch = YES;
		minus.adjustsImageWhenHighlighted = NO;
		UIImage *switchImage = [UIImage imageNamed:@"ListEditingSwitch.png"];
		if (switchImage)
			[minus setBackgroundImage:switchImage forState:UIControlStateNormal];
		UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(8, 14, 14, 2)];
		bar.backgroundColor = [UIColor whiteColor];
		bar.userInteractionEnabled = NO;
		[minus addSubview:bar];
		[minus addTarget:self action:@selector(removeControlTapped:) forControlEvents:UIControlEventTouchUpInside];
		[cell.contentView addSubview:minus];
	}
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.displayAction)
		row.displayAction();
	UGTableSection *section = [self sectionAtIndex:indexPath.section];
	if (!UGTableScreenShouldRequestMore(section.hasMore, section.loadMoreAction != nil, self.tableRequestingMore, indexPath.row, (NSInteger)section.rows.count, kUGTableScreenLoadMoreThreshold))
		return;
	self.tableRequestingMore = YES;
	section.loadMoreAction();
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.endDisplayAction)
		row.endDisplayAction();
	if (UGTableScreenShouldCancelImage(row.imageSource))
		[row.imageSource rowImageDidEndDisplaying];
	if ([cell respondsToSelector:@selector(endDisplayingSlot)])
		[(id<UGTableSlotCell>)cell endDisplayingSlot];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
	[self prefetchVisibleImages];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (!decelerate)
		[self prefetchVisibleImages];
}

- (void)prefetchVisibleImages {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows)
		[rows addObject:[self rowAtIndexPath:path]];
	for (UGTableRow *row in UGTableScreenRowsWithImages(rows))
		[row.imageSource rowImageForTitle:row.title];
}

- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.accessoryAction)
		row.accessoryAction(indexPath);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	self.selectedRowRect = [tableView rectForRowAtIndexPath:indexPath];
	UGTableScreenSelection selection = UGTableScreenSelectionForRow(row);
	if (selection == UGTableScreenSelectionCopy)
		[self copyRow:row atIndexPath:indexPath];
	else if (selection == UGTableScreenSelectionRun)
		row.action();
	else if (selection == UGTableScreenSelectionChoose)
		[self chooseRow:row atIndexPath:indexPath];
}

- (void)chooseRow:(UGTableRow *)row atIndexPath:(NSIndexPath *)indexPath {
	NSArray *titles = UGTableScreenChoiceTitles(row.choiceOptions, row.choiceCurrent);
	NSArray *options = row.choiceOptions;
	__weak typeof(self) weakSelf = self;
	self.tableChoiceSheet = [[UGTableKit environment] presentChoiceWithTitle:row.choiceTitle ?: row.title titles:titles target:self fromRect:[self.tableView rectForRowAtIndexPath:indexPath] inView:self.tableView selected:^(NSInteger index) {
		UGTableScreenController *strongSelf = weakSelf;
		if (strongSelf)
			strongSelf.tableChoiceSheet = nil;
		if (!strongSelf || index < 0)
			return;
		UGTableOption *option = options[(NSUInteger)index];
		row.choose(option.value);
		[strongSelf refreshScreen];
	}];
}

- (void)copyRow:(UGTableRow *)row atIndexPath:(NSIndexPath *)indexPath {
	[[UIPasteboard generalPasteboard] setString:UGTableScreenCopyLine(row.title, row.detail)];
	NSString *identifier = row.identifier;
	self.rowCopiedIdentifier = identifier;
	[self.tableView reloadRowsAtIndexPaths:@[ indexPath ] withRowAnimation:UITableViewRowAnimationNone];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(UGTableScreenCopiedIndicatorInterval() * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			UGTableScreenController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.rowCopiedIdentifier isEqualToString:identifier])
				return;
			strongSelf.rowCopiedIdentifier = nil;
			NSIndexPath *current = UGTableScreenIndexPathForIdentifier(strongSelf.screen, identifier);
			if (current)
				[strongSelf.tableView reloadRowsAtIndexPaths:@[ current ] withRowAnimation:UITableViewRowAnimationNone];
		});
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	return UGTableScreenCanEditRow(row.removeControl, row.removeAction != nil, [self sectionAtIndex:indexPath.section].removeAction != nil);
}

- (NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	NSString *title = row.removeAction ? row.removeTitle : [self sectionAtIndex:indexPath.section].removeTitle;
	NSCAssert(title.length, @"a row that can be removed names its swipe button");
	return title;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
	 forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (editingStyle != UITableViewCellEditingStyleDelete)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.removeAction) {
		row.removeAction();
		return;
	}
	UGTableSection *section = [self sectionAtIndex:indexPath.section];
	section.removeAction((NSInteger)indexPath.row);
	[section removeRowAtIndex:(NSInteger)indexPath.row];
	[tableView deleteRowsAtIndexPaths:@[ indexPath ] withRowAnimation:UITableViewRowAnimationAutomatic];
}

- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath {
	return [self sectionAtIndex:indexPath.section].reorderAction != nil;
}

- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)sourceIndexPath
	toProposedIndexPath:(NSIndexPath *)proposedDestinationIndexPath {
	return sourceIndexPath.section == proposedDestinationIndexPath.section ? proposedDestinationIndexPath : sourceIndexPath;
}

- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)sourceIndexPath
	toIndexPath:(NSIndexPath *)destinationIndexPath {
	UGTableSection *section = [self sectionAtIndex:sourceIndexPath.section];
	section.reorderAction((NSInteger)sourceIndexPath.row, (NSInteger)destinationIndexPath.row);
	[section moveRowFromIndex:(NSInteger)sourceIndexPath.row toIndex:(NSInteger)destinationIndexPath.row];
}

- (void)plateTapped:(UIButton *)sender {
	UGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:UGTableScreenCellContaining(sender)]];
	if (row.action && row.enabled)
		row.action();
}

- (void)switchChanged:(UISwitch *)toggle {
	NSIndexPath *path = [self.tableView indexPathForCell:UGTableScreenCellContaining(toggle)];
	UGTableRow *row = [self rowAtIndexPath:path];
	if (row.switchChanged)
		row.switchChanged(toggle.on);
	UGTableRow *current = [self rowAtIndexPath:path];
	if (current.kind == UGTableRowKindSwitch)
		toggle.on = current.on;
}

- (void)markerTapped:(UIButton *)marker {
	UGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:UGTableScreenCellContaining(marker)]];
	if (row.markerAction)
		row.markerAction();
}

- (void)focusRequestedField {
	NSIndexPath *path = UGTableScreenFocusIndexPath(self.screen);
	if (path)
		[[self textFieldAtIndexPath:path] becomeFirstResponder];
}

- (void)shakeTextFields {
	for (NSUInteger section = 0; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			if (((UGTableRow *)rows[index]).kind != UGTableRowKindText)
				continue;
			UITextField *field = [self textFieldAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section]];
			if (field != nil && !field.hidden)
				UGTableScreenShakeField(field, field.frame, 6);
		}
	}
}

- (UITextField *)textFieldAtIndexPath:(NSIndexPath *)indexPath {
	[self.tableView layoutIfNeeded];
	return UGTableScreenFieldInCell([self.tableView cellForRowAtIndexPath:indexPath]);
}

- (NSIndexPath *)textRowAfter:(NSIndexPath *)indexPath {
	return UGTableScreenTextRowAfter(self.screen, indexPath);
}

- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	UGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:UGTableScreenCellContaining(field)]];
	return UGTableScreenTextAccepts(row.textLimit, field.text ?: @"", range, string);
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(field)];
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	NSIndexPath *next = row.returnsToNext ? [self textRowAfter:indexPath] : nil;
	switch (UGTableScreenReturnAction(row.submitAction != nil, row.returnsToNext, next != nil)) {
		case UGTableReturnActionSubmit:
			row.submitAction();
			return NO;
		case UGTableReturnActionResign:
			[field resignFirstResponder];
			return NO;
		case UGTableReturnActionFocusNext:
			[self.tableView scrollToRowAtIndexPath:next atScrollPosition:UITableViewScrollPositionNone animated:NO];
			[[self textFieldAtIndexPath:next] becomeFirstResponder];
			return NO;
	}
	return NO;
}

- (void)addMultilineTextToCell:(UITableViewCell *)cell row:(UGTableRow *)row {
	cell.textLabel.text = nil;
	cell.detailTextLabel.text = nil;
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	CGFloat inset = kUGTableScreenRowInset;
	CGFloat width = cell.contentView.bounds.size.width - inset * 2;
	UITextView *view = [[UITextView alloc] initWithFrame:CGRectMake(inset, 4, width, kUGTableScreenMultilineTextHeight - 8)];
	view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	view.backgroundColor = [UIColor clearColor];
	view.font = [UIFont systemFontOfSize:16];
	view.textColor = [self titleColourForTone:row.tone];
	view.text = row.textValue;
	view.editable = !row.disabled;
	view.delegate = self;
	view.tag = kUGTableScreenMultilineTag;
	[cell.contentView addSubview:view];

	UILabel *placeholder = [[UILabel alloc] initWithFrame:CGRectMake(inset + 8, 8, width - 16, 20)];
	placeholder.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	placeholder.tag = kUGTableScreenPlaceholderTag;
	placeholder.backgroundColor = [UIColor clearColor];
	placeholder.font = view.font;
	placeholder.textColor = [[UGTableKit environment] secondaryTextColour];
	placeholder.text = row.placeholder;
	placeholder.hidden = row.textValue.length > 0;
	[cell.contentView addSubview:placeholder];
}

- (void)textViewDidChange:(UITextView *)textView {
	UIView *placeholder = [textView.superview viewWithTag:kUGTableScreenPlaceholderTag];
	placeholder.hidden = textView.text.length > 0;
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(textView)];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.textChanged)
		row.textChanged(textView.text);
}

- (void)textFieldChanged:(UITextField *)field {
	UGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:UGTableScreenCellContaining(field)]];
	if (row.textSanitizer != UGTableTextSanitizerNone) {
		NSString *clean = [UGTableRow sanitizedText:field.text ?: @"" sanitizer:row.textSanitizer];
		if (![clean isEqualToString:field.text])
			field.text = clean;
	}
	if (row.textChanged)
		row.textChanged(field.text);
	if (row.debounceAction)
		[self scheduleDebounceForRow:row];
}

- (void)textFieldDidBeginEditing:(UITextField *)field {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(field)];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.prefillText.length && !field.text.length) {
		field.text = row.prefillText;
		if (row.textChanged)
			row.textChanged(field.text);
	}
	if (row.focusAction)
		row.focusAction();
}

- (void)textFieldDidEndEditing:(UITextField *)field {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(field)];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.blurAction)
		row.blurAction();
}

- (void)removeControlTapped:(UIButton *)sender {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(sender)];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.removeAction)
		row.removeAction();
}

- (UIButton *)dismissAccessoryButton {
	UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
	close.frame = CGRectMake(0, 0, 34, 34);
	UIImage *clear = [UIImage imageNamed:@"ClearInput.png"];
	if (clear) {
		[close setImage:clear forState:UIControlStateNormal];
		[close setImage:([UIImage imageNamed:@"ClearInput_Pressed.png"] ?: clear) forState:UIControlStateHighlighted];
	} else {
		close.titleLabel.font = [UIFont boldSystemFontOfSize:17];
		[close setTitle:@"x" forState:UIControlStateNormal];
		[close setTitleColor:[[UGTableKit environment] secondaryTextColour] forState:UIControlStateNormal];
	}
	close.accessibilityLabel = [[UGTableKit environment] localizedClose];
	[close addTarget:self action:@selector(dismissRowTapped:) forControlEvents:UIControlEventTouchUpInside];
	return close;
}

- (void)dismissRowTapped:(UIButton *)sender {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:UGTableScreenCellContaining(sender)];
	if (!indexPath)
		return;
	UGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.dismissAction)
		row.dismissAction();
}

- (void)adoptEditedTextInScreen:(UGTableScreen *)screen {
	for (NSIndexPath *indexPath in self.tableView.indexPathsForVisibleRows) {
		UITextField *field = UGTableScreenFieldInCell([self.tableView cellForRowAtIndexPath:indexPath]);
		if (!field.isFirstResponder)
			continue;
		NSString *identifier = [self rowAtIndexPath:indexPath].identifier;
		for (UGTableSection *section in screen.sections) {
			for (UGTableRow *row in section.rows) {
				if ([row.identifier isEqualToString:identifier])
					row.textValue = field.text;
			}
		}
	}
}

- (void)scheduleDebounceForRow:(UGTableRow *)row {
	if (!self.tableDebounceGenerations)
		self.tableDebounceGenerations = [NSMutableDictionary dictionary];
	NSUInteger generation = [self.tableDebounceGenerations[row.identifier] unsignedIntegerValue] + 1;
	self.tableDebounceGenerations[row.identifier] = @(generation);
	__weak UGTableScreenController *weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(row.debounceDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		UGTableScreenController *controller = weakSelf;
		if (controller && [controller.tableDebounceGenerations[row.identifier] unsignedIntegerValue] == generation && row.debounceAction)
			row.debounceAction();
	});
}

@end
