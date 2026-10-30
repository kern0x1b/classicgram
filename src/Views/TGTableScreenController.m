#import "TGTableScreenController.h"
#import "TGSegmentedSwitch.h"
#import "TGGroupedCaption.h"
#import "TGIcons.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGComplaintAlert.h"
#import "TGTableBarItem.h"
#import "TGTableOption.h"
#import "TGTableRow.h"
#import "TGTableScreenLayout.h"
#import "TGTableRichFooterView.h"
#import "TGTableSlot.h"
#import "TGContactName.h"
#import "TGContactRowMetrics.h"
#import "TGTableAvatarLoader.h"
#import "TGTableSection.h"
#import "TGTableUnreadBadge.h"
#import "TGTheme.h"

@interface TGTableScreenController () <TGTableScreenOwner, UISearchBarDelegate, UITextFieldDelegate>
@property (nonatomic, strong, readwrite) TGTableScreen *screen;
@property (nonatomic, copy) TGTableScreenBuilder tableBuildScreen;
@property (nonatomic, assign) TGTableStyle tableStyle;
@property (nonatomic, copy) NSString *rowCopiedIdentifier;
@property (nonatomic, strong) TGActionSheet *tableChoiceSheet;
@property (nonatomic, strong) TGTableAvatarLoader *rowAvatarLoader;
@property (nonatomic, assign) BOOL tableRequestingMore;
@property (nonatomic, strong) UISearchBar *tableSearchBar;
@property (nonatomic, strong) UIView *tableSearchHeader;
@property (nonatomic, strong) UILabel *tableSearchStatusLabel;
@property (nonatomic, strong) UIView *tableEmptyView;
@property (nonatomic, assign) CGFloat tableHeaderHeight;
@property (nonatomic, strong) TGSegmentedSwitch *tableSegmentedControl;
@property (nonatomic, strong) UIView *tableSegmentedBar;
@property (nonatomic, strong) UIView *tableHeaderContainer;
@property (nonatomic, strong) UIView *tableBottomBar;
@property (nonatomic, strong) UIView *tableBottomBarLine;
@property (nonatomic, strong) UIButton *tableBottomButton;
@property (nonatomic, assign) TGActionButtonKind tableBottomButtonKind;
@property (nonatomic, assign) BOOL rowRevealedChecked;
@property (nonatomic, strong) NSMutableDictionary *tableDebounceGenerations;
@end

static const CGFloat kTGTableScreenTextFieldWidth = 180;
static const CGFloat kTGTableScreenRowInset = 15;
static const CGFloat kTGTableScreenMarkerSize = 34;
static const CGFloat kTGTableScreenMarkerSpace = 44;
static const CGFloat kTGTableScreenMarkerUnmarkedAlpha = 0.22f;
static const CGFloat kTGTableScreenBottomBarHeight = 60;
static const NSInteger kTGTableScreenLoadMoreThreshold = 3;
static const NSInteger kTGTableScreenPrefixTag = 0x7450;
static const NSInteger kTGTableScreenColumnTag = 0x7451;
static const CGFloat kTGTableScreenRemoveIndent = 38;

static UITableViewCell *TGTableScreenCellContaining(UIView *view) {
	while (view && ![view isKindOfClass:[UITableViewCell class]])
		view = view.superview;
	return (UITableViewCell *)view;
}

static UITextField *TGTableScreenFieldInCell(UITableViewCell *cell) {
	for (UIView *view in cell.contentView.subviews) {
		if ([view isKindOfClass:[UITextField class]])
			return (UITextField *)view;
	}
	return [cell.accessoryView isKindOfClass:[UITextField class]] ? (UITextField *)cell.accessoryView : nil;
}

static UIFont *TGTableTextFont(TGTableTextStyle style, UIFont *kindDefault) {
	if (style == TGTableTextStyleSystem)
		return nil;
	if (style == TGTableTextStyleBold17)
		return [UIFont boldSystemFontOfSize:17];
	if (style == TGTableTextStyleRegular15)
		return [UIFont systemFontOfSize:15];
	if (style == TGTableTextStyleRegular12)
		return [UIFont systemFontOfSize:12];
	if (style == TGTableTextStyleRegular24)
		return [UIFont systemFontOfSize:24];
	if (style == TGTableTextStyleRegular28)
		return [UIFont systemFontOfSize:28];
	if (style == TGTableTextStyleBold14)
		return [UIFont boldSystemFontOfSize:14];
	if (style == TGTableTextStyleRegular16)
		return [UIFont systemFontOfSize:16];
	return kindDefault;
}

static UIFont *TGTableScreenSubtitleDetailFont(void) {
	static UIFont *font = nil;
	if (!font)
		font = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil] detailTextLabel].font;
	return font;
}

static CGFloat TGTableScreenDetailLineHeight(TGTableTextStyle style) {
	UIFont *font = TGTableTextFont(style, [UIFont systemFontOfSize:13]);
	return (font ?: TGTableScreenSubtitleDetailFont()).lineHeight;
}

@implementation TGTableScreenController

- (instancetype)initWithBuilder:(TGTableScreenBuilder)builder style:(TGTableStyle)style {
	self = [super initWithStyle:style == TGTableStylePlain ? UITableViewStylePlain : UITableViewStyleGrouped];
	if (self) {
		self.tableBuildScreen = builder;
		self.tableStyle = style;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.rowAvatarLoader = [[TGTableAvatarLoader alloc] init];
	__weak typeof(self) weakSelf = self;
	self.rowAvatarLoader.photoLoaded = ^(int64_t userId) {
		[weakSelf avatarLoaded:userId];
	};
	self.rowAvatarLoader.chatPhotoLoaded = ^(int64_t chatId) {
		[weakSelf chatAvatarLoaded:chatId];
	};
	UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(rowHeld:)];
	[self.tableView addGestureRecognizer:hold];
	self.screen = [self buildCurrentScreen];
	self.title = self.screen.title;
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = self.tableStyle == TGTableStylePlain ? [[TGTheme shared] listBackgroundColour] : TGGroupedListBackground();
	if (self.tableStyle == TGTableStylePlain)
		self.tableView.separatorColor = [[TGTheme shared] separatorColour];
	else if (TGTableScreenUsesGroupedSeparator(self.screen))
		self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];
	if (self.screen.fidelity.separator == TGTableSeparatorNone)
		self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	[self updateBarItems];
	[self updateRefreshControl];
}

- (void)updateBarItems {
	[self updateTableHeader];
	[self updateBottomBar];

	NSMutableArray *left = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.screen.leftBarItems.count; index++) {
		UIBarButtonItem *item = [self barButtonForItem:self.screen.leftBarItems[index] tag:index selector:@selector(leftBarItemTapped:)];
		if (item)
			[left addObject:item];
	}
	if (self.screen.closesWithDone && self.screen.leftBarItems.count == 0)
		[left addObject:[TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES target:self action:@selector(doneTapped)]];
	if (left.count == 0 && self.screen.editable && self.screen.editableLeft)
		[left addObject:[self editBarItem]];
	self.navigationItem.leftBarButtonItems = left.count ? left : nil;

	NSMutableArray *right = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.screen.rightBarItems.count; index++) {
		UIBarButtonItem *item = [self barButtonForItem:self.screen.rightBarItems[index] tag:index selector:@selector(rightBarItemTapped:)];
		if (item)
			[right insertObject:item atIndex:0];
	}
	if (right.count == 0 && self.screen.editable && !self.screen.editableLeft)
		[right addObject:[self editBarItem]];
	self.navigationItem.rightBarButtonItems = right.count ? right : nil;
}

- (UIBarButtonItem *)barButtonForItem:(TGTableBarItem *)item tag:(NSInteger)tag selector:(SEL)selector {
	if (item.busy)
		return [self busyBarItem];
	if (item.hidden || !item.title || !item.action)
		return nil;
	UIBarButtonItem *button = [TGIcons headerBarButtonItemWithTitle:item.title bold:item.bold target:self action:selector];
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
	return [TGIcons headerBarButtonItemWithTitle:(editing ? TGStr_Common_Done() : TGStr_Common_Edit())
											bold:editing target:self action:@selector(editToggled)];
}

- (void)editToggled {
	[self setEditing:!self.isEditing animated:YES];
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	[super setEditing:editing animated:animated];
	if (self.isViewLoaded)
		[self updateBarItems];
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
		self.tableSearchStatusLabel.textColor = [[TGTheme shared] secondaryTextColour];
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
	UIView *lower = nil;
	if (!self.screen.searchChanged || self.screen.searchHidden) {
		self.tableSearchBar = nil;
		self.tableSearchHeader = nil;
		self.tableSearchStatusLabel = nil;
		lower = [[TGTheme shared] groupedCommentViewWithText:self.screen.intro width:width];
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
	[container addSubview:[self slotCellForData:self.screen.tableHeaderSlotData frame:CGRectMake(0, 0, width, slotHeight)]];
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
		self.tableSegmentedControl = [[TGSegmentedSwitch alloc] initWithStyle:self.screen.segmentedStyle divided:self.screen.segmentedDivided];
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
	CGFloat height = TGSegmentedBarHeight(self.screen.segmentedStyle);
	self.tableSegmentedBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, height)];
	self.tableSegmentedBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.tableSegmentedBar.clipsToBounds = YES;
	switch (self.screen.segmentedBarBackground) {
		case TGSegmentedBarBackgroundPlate: {
			UIImage *plate = [[UIImage imageNamed:@"Footer.png"] stretchableImageWithLeftCapWidth:1 topCapHeight:0];
			self.tableSegmentedBar.backgroundColor = [UIColor colorWithPatternImage:plate];
			break;
		}
		case TGSegmentedBarBackgroundList:
			self.tableSegmentedBar.backgroundColor = [[TGTheme shared] listBackgroundColour];
			break;
		case TGSegmentedBarBackgroundScope: {
			UIImageView *plate = [[UIImageView alloc] initWithFrame:self.tableSegmentedBar.bounds];
			plate.image = [UIImage imageNamed:@"SearchBarScopeBarBackground.png"];
			plate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
			[self.tableSegmentedBar addSubview:plate];
			break;
		}
	}
	if (self.screen.segmentedBarBackground != TGSegmentedBarBackgroundScope) {
		UIView *hairline = [[UIView alloc] initWithFrame:CGRectMake(0, height - 1, 0, 1)];
		hairline.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
		hairline.backgroundColor = [[TGTheme shared] separatorColour];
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
	CGFloat top = 0;
	if (shown) {
		top = TGSegmentedBarHeight(self.screen.segmentedStyle);
		[host addSubview:self.tableSegmentedBar];
		self.tableSegmentedBar.frame = CGRectMake(0, 0, width, top);
		self.tableSegmentedControl.frame = TGSegmentedControlFrame(self.screen.segmentedStyle, width);
	} else {
		[self.tableSegmentedBar removeFromSuperview];
	}
	self.tableView.frame = CGRectMake(0, top, width, CGRectGetHeight(host.bounds) - top);
}

- (void)segmentedChanged:(TGSegmentedSwitch *)control {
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
		TGActionButtonKind kind = self.screen.bottomButtonDestructive ? TGActionButtonKindDestructive
			: self.screen.bottomButtonPositive ? TGActionButtonKindPositive : TGActionButtonKindNeutral;
		if (self.tableBottomButton && self.tableBottomButtonKind != kind) {
			[self.tableBottomButton removeFromSuperview];
			self.tableBottomButton = nil;
		}
		if (!self.tableBottomBar) {
			self.tableBottomBar = [[UIView alloc] initWithFrame:CGRectZero];
			self.tableBottomBar.backgroundColor = self.tableView.backgroundColor;
			self.tableBottomBarLine = [[UIView alloc] initWithFrame:CGRectZero];
			self.tableBottomBarLine.backgroundColor = [[TGTheme shared] separatorColour];
			[self.tableBottomBar addSubview:self.tableBottomBarLine];
		}
		if (!self.tableBottomButton) {
			self.tableBottomButton = [TGIcons actionButtonWithTitle:@"" kind:kind
				target:self action:@selector(bottomButtonTapped)];
			self.tableBottomButtonKind = kind;
			[self.tableBottomBar addSubview:self.tableBottomButton];
		}
		[self.tableBottomButton setTitle:self.screen.bottomButtonTitle forState:UIControlStateNormal];
		[TGIcons setActionButton:self.tableBottomButton enabled:self.screen.bottomButtonEnabled];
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
		inset = kTGTableScreenBottomBarHeight;
		self.tableBottomBar.frame = CGRectMake(CGRectGetMinX(table), CGRectGetMaxY(table) - inset, width, inset);
		self.tableBottomBarLine.frame = CGRectMake(0, 0, width, 1.0f / [UIScreen mainScreen].scale);
		self.tableBottomButton.frame = CGRectMake(kTGTableScreenRowInset, 8, width - kTGTableScreenRowInset * 2, 44);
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
	[self layoutTableEmptyState];
	[self layoutSegmentedBar];
	[self layoutBottomBar];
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
	TGTableBarItem *item = items[index];
	if (item.action)
		item.action();
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	if (TGTableScreenReloadsOnAppear(self.screen))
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
			if (((TGTableRow *)rows[index]).checked) {
				NSIndexPath *path = [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
				[self.tableView scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
				return;
			}
		}
	}
}

- (TGTableScreen *)buildCurrentScreen {
	TGTableScreen *screen = self.tableBuildScreen();
	screen.owner = self;
	return screen;
}

- (CGRect)rectForRowWithIdentifier:(NSString *)identifier {
	NSInteger section = 0;
	for (TGTableSection *candidate in self.screen.sections) {
		NSInteger row = 0;
		for (TGTableRow *item in candidate.rows) {
			if ([item.identifier isEqualToString:identifier])
				return [self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
			row++;
		}
		section++;
	}
	return CGRectZero;
}

- (void)refreshScreen {
	[self reloadWithScreen:[self buildCurrentScreen]];
}

- (void)updateEmptyState {
	BOOL showsEmpty = self.screen.emptyTitle.length != 0;
	for (TGTableSection *section in self.screen.sections) {
		if (section.rows.count || section.loading)
			showsEmpty = NO;
	}
	NSString *status = showsEmpty ? nil : [self centredStatusText];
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
		textLabel.textColor = [[TGTheme shared] secondaryTextColour];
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

- (void)screen:(TGTableScreen *)screen requestFinishedWithPolicy:(TGTableRequestPolicy)policy errorText:(NSString *)errorText {
	if (policy & TGTableRequestPolicyReload)
		[self refreshScreen];
	if (policy & TGTableRequestPolicyAlert)
		TGPrivacyComplain(errorText);
	if (policy & TGTableRequestPolicyPop)
		[self.navigationController popViewControllerAnimated:YES];
}

- (void)screen:(TGTableScreen *)screen confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_Cancel() okButtonTitle:button completionBlock:^(bool okButtonPressed) {
		if (okButtonPressed)
			perform();
	}];
	[alert show];
}

- (void)screen:(TGTableScreen *)screen promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	__weak TGAlertView *weakAlert = nil;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_Cancel() okButtonTitle:button completionBlock:^(bool okButtonPressed) {
		if (okButtonPressed)
			perform([weakAlert textFieldAtIndex:0].text);
	}];
	weakAlert = alert;
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	UITextField *field = [alert textFieldAtIndex:0];
	field.placeholder = placeholder;
	field.keyboardType = keyboard == TGTableKeyboardNumber ? UIKeyboardTypeNumberPad : UIKeyboardTypeDefault;
	field.text = initial;
	[alert show];
}

- (void)screen:(TGTableScreen *)screen openURL:(NSString *)url {
	NSURL *target = [NSURL URLWithString:url];
	NSCAssert(target, @"a row opens a URL that parses, got '%@'", url);
	[[UIApplication sharedApplication] openURL:target];
}

- (void)screen:(TGTableScreen *)screen pushController:(UIViewController *)controller {
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)replaceScreen:(TGTableScreen *)screen {
	self.screen = screen;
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

- (void)reloadWithScreen:(TGTableScreen *)screen {
	if (self.isViewLoaded)
		[self adoptEditedTextInScreen:screen];
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	BOOL diffed = self.isViewLoaded && !TGTableScreenRichFootersChanged(self.screen, screen)
		&& TGTableScreenRowChanges(self.screen, screen, &removed, &inserted, &changed);
	NSIndexSet *footers = diffed ? TGTableScreenFooterChanges(self.screen, screen) : nil;
	NSString *copiedIdentifier = self.rowCopiedIdentifier;
	self.screen = screen;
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
	NSIndexPath *copied = copiedIdentifier ? TGTableScreenIndexPathForIdentifier(self.screen, copiedIdentifier) : nil;
	if (copied && ![paths containsObject:copied])
		[paths addObject:copied];
	if (paths.count)
		[self.tableView reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];
}

- (void)updateFooterAtSection:(NSInteger)section {
	UIView *footer = [self.tableView footerViewForSection:section];
	if (!footer)
		return;
	TGTableSection *own = [self sectionAtIndex:section];
	[[TGTheme shared] setGroupedCommentText:own.effectiveFooter positive:own.footerPositive inView:footer];
}

- (void)avatarLoaded:(int64_t)userId {
	[self reloadAvatarRowsForChat:NO identifier:userId];
}

- (void)chatAvatarLoaded:(int64_t)chatId {
	[self reloadAvatarRowsForChat:YES identifier:chatId];
}

- (void)reloadAvatarRowsForChat:(BOOL)chat identifier:(int64_t)identifier {
	NSMutableArray *paths = [NSMutableArray array];
	for (NSUInteger section = 0; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			TGTableRow *row = rows[index];
			int64_t rowIdentifier = chat ? row.avatarChatId : row.avatarUserId;
			if (row.kind == TGTableRowKindAvatar && row.avatarIsChat == chat && rowIdentifier == identifier)
				[paths addObject:[NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section]];
		}
	}
	if (paths.count)
		[self.tableView reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];
}

- (TGTableSection *)sectionAtIndex:(NSInteger)index {
	return self.screen.sections[(NSUInteger)index];
}

- (TGTableRow *)rowAtIndexPath:(NSIndexPath *)indexPath {
	return TGTableScreenRowAtIndexPath(self.screen, indexPath);
}

- (void)rowHeld:(UILongPressGestureRecognizer *)recogniser {
	if (recogniser.state != UIGestureRecognizerStateBegan)
		return;
	NSIndexPath *indexPath = [self.tableView indexPathForRowAtPoint:[recogniser locationInView:self.tableView]];
	if (!indexPath)
		return;
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.longPressAction)
		row.longPressAction();
}

- (NSString *)detailForRow:(TGTableRow *)row {
	if (row.copyable && [row.identifier isEqualToString:self.rowCopiedIdentifier])
		return self.screen.copiedText;
	return row.detail;
}

- (UIColor *)titleColourForTone:(TGTableRowTone)tone {
	if (tone == TGTableRowTonePrimary)
		return [[TGTheme shared] primaryTextColour];
	if (tone == TGTableRowToneMuted)
		return [[TGTheme shared] secondaryTextColour];
	if (tone == TGTableRowToneAccent)
		return [[TGTheme shared] groupedActionColour];
	if (tone == TGTableRowToneInfo)
		return [[TGTheme shared] groupedInfoColour];
	if (tone == TGTableRowToneDestructive)
		return [[TGTheme shared] groupedDestructiveColour];
	if (tone == TGTableRowToneDisabled)
		return [[TGTheme shared] groupedDisabledColour];
	return [[TGTheme shared] groupedTitleColour];
}

- (UIColor *)subtitleDetailColourForTone:(TGTableRowTone)tone {
	if (tone == TGTableRowToneDestructive)
		return [[TGTheme shared] groupedDestructiveColour];
	if (tone == TGTableRowToneDisabled)
		return [[TGTheme shared] groupedDisabledColour];
	return [[TGTheme shared] secondaryTextColour];
}

- (UIColor *)detailColourForTone:(TGTableRowTone)tone {
	return tone == TGTableRowToneMuted ? [[TGTheme shared] secondaryTextColour] : [[TGTheme shared] cellDetailColour];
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
	NSArray *sections = self.screen.sections;
	for (NSUInteger section = 0; section < sections.count; section++) {
		if ([((TGTableSection *)sections[section]).identifier isEqualToString:title])
			return (NSInteger)section;
	}
	return 0;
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
	TGTableSection *own = [self sectionAtIndex:section];
	if (self.tableStyle == TGTableStylePlain) {
		if (own.headerSlotData)
			return own.headerSlotHeight;
		return own.header.length ? tableView.sectionHeaderHeight : 0;
	}
	CGFloat height = TGTableScreenHeaderHeight(own.header, [self untitledHeaderHeightForSection:section]) + own.headerSlotHeight;
	return height == TGTableFidelityUIKit ? tableView.sectionHeaderHeight : height;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	TGTableSection *own = [self sectionAtIndex:section];
	CGFloat width = tableView.bounds.size.width;
	if (self.tableStyle == TGTableStylePlain)
		return own.headerSlotData ? [self slotCellForData:own.headerSlotData frame:CGRectMake(0, 0, width, own.headerSlotHeight)] : nil;
	if (!own.header.length && [self untitledHeaderHeightForSection:section] == TGTableFidelityUIKit)
		return nil;
	UIView *header = [[TGTheme shared] groupedHeaderViewWithTitle:own.header width:width];
	if (!own.headerSlotData)
		return header;
	if (!header)
		header = [[UIView alloc] init];
	CGFloat titleHeight = TGTableScreenHeaderHeight(own.header, [self untitledHeaderHeightForSection:section]);
	UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, titleHeight + own.headerSlotHeight)];
	container.backgroundColor = [UIColor clearColor];
	header.frame = CGRectMake(0, 0, width, titleHeight);
	header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[container addSubview:header];
	[container addSubview:[self slotCellForData:own.headerSlotData frame:CGRectMake(0, titleHeight, width, own.headerSlotHeight)]];
	return container;
}

- (UITableViewCell *)slotCellForData:(id<TGTableSlotData>)data frame:(CGRect)frame {
	UITableViewCell *slot = [[[data slotCellClass] alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
	[(id<TGTableSlotCell>)slot configureWithSlotData:data];
	slot.frame = frame;
	slot.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	return slot;
}

- (CGFloat)untitledFooterHeightForSection:(NSInteger)section {
	NSNumber *own = [self sectionAtIndex:section].untitledFooterHeight;
	return own ? own.doubleValue : self.screen.fidelity.untitledFooterHeight;
}

- (NSString *)centredStatusText {
	if (self.tableStyle != TGTableStylePlain)
		return nil;
	for (TGTableSection *section in self.screen.sections) {
		if (section.rows.count)
			return nil;
	}
	for (TGTableSection *section in self.screen.sections) {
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
	TGTableSection *own = [self sectionAtIndex:section];
	if (own.richFooter.length)
		return TGTableRichFooterHeight(own.richFooter, tableView.bounds.size.width);
	NSString *footer = [self footerTextForSection:section];
	if (self.tableStyle == TGTableStylePlain)
		return footer.length ? tableView.sectionFooterHeight : 0;
	CGFloat measured = [[TGTheme shared] groupedCommentHeightForText:footer width:tableView.bounds.size.width];
	CGFloat height = TGTableScreenFooterHeight(footer, measured, [self untitledFooterHeightForSection:section]);
	return height == TGTableFidelityUIKit ? tableView.sectionFooterHeight : height;
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	TGTableSection *own = [self sectionAtIndex:section];
	if (own.richFooter.length)
		return [TGTableRichFooterView viewWithText:own.richFooter width:tableView.bounds.size.width link:own.richFooterLink];
	if (self.tableStyle == TGTableStylePlain)
		return nil;
	if (!own.effectiveFooter.length && [self untitledFooterHeightForSection:section] == TGTableFidelityUIKit)
		return nil;
	return [[TGTheme shared] groupedCommentViewWithText:own.effectiveFooter
												  width:tableView.bounds.size.width
											   positive:own.footerPositive];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.kind == TGTableRowKindComponent)
		return row.componentHeight;
	CGFloat detailLineHeight = row.detailLines > 1 ? TGTableScreenDetailLineHeight(row.detailStyle) : 0;
	if (row.kind == TGTableRowKindAvatar)
		return TGTableScreenDetailRowHeight(kContactRowHeight, row.detailLines, detailLineHeight);
	CGFloat height = TGTableScreenRowHeight(row.kind, TGActionRowHeight(), self.screen.fidelity.rowHeight);
	return TGTableScreenDetailRowHeight(height == TGTableFidelityUIKit ? tableView.rowHeight : height, row.detailLines, detailLineHeight);
}

- (UITableViewCell *)componentCellForRow:(TGTableRow *)row tableView:(UITableView *)tableView {
	Class cellClass = [row.componentData slotCellClass];
	NSString *reuse = NSStringFromClass(cellClass);
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[cellClass alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuse];
	}
	cell.selectionStyle = row.action ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
	[(id<TGTableSlotCell>)cell configureWithSlotData:row.componentData];
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.kind == TGTableRowKindComponent)
		return [self componentCellForRow:row tableView:tableView];
	BOOL avatared = row.kind == TGTableRowKindAvatar;
	BOOL subtitled = row.kind == TGTableRowKindSubtitle || row.kind == TGTableRowKindImage || avatared;
	NSString *reuse = subtitled ? [NSString stringWithFormat:@"%@.%ld.%ld", avatared ? @"avatar" : @"subtitle", (long)row.titleStyle, (long)row.detailStyle] : @"row";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[UITableViewCell alloc] initWithStyle:subtitled ? UITableViewCellStyleSubtitle : UITableViewCellStyleValue1
									  reuseIdentifier:reuse];
		if (subtitled) {
			UIFont *titleFont = TGTableTextFont(row.titleStyle, avatared ? [UIFont systemFontOfSize:17] : [UIFont boldSystemFontOfSize:16]);
			if (titleFont)
				cell.textLabel.font = titleFont;
			UIFont *detailFont = TGTableTextFont(row.detailStyle, [UIFont systemFontOfSize:13]);
			if (detailFont)
				cell.detailTextLabel.font = detailFont;
		}
	}
	[TGIcons removeActionButtonFromCell:cell];
	for (UIView *view in [cell.contentView.subviews copy]) {
		if ([view isKindOfClass:[UITextField class]] || view.tag == kTGTableScreenPrefixTag || view.tag == kTGTableScreenColumnTag)
			[view removeFromSuperview];
	}
	if ([cell.accessoryView isKindOfClass:[UITextField class]])
		cell.accessoryView = nil;
	[[TGTheme shared] styleCell:cell];
	if (TGTableRowIsPlate(row.kind)) {
		TGActionButtonKind plate = row.kind == TGTableRowKindDestructiveAction ? TGActionButtonKindDestructive : TGActionButtonKindNeutral;
		UIButton *button = [TGIcons actionButtonInCell:cell title:row.title kind:plate target:self action:@selector(plateTapped:)];
		[TGIcons setActionButton:button enabled:row.enabled];
		return cell;
	}

	cell.textLabel.text = row.title;
	if (TGTableScreenAlignsTextLeading(self.screen, row.kind))
		cell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();
	cell.textLabel.numberOfLines = row.titleLines;
	cell.detailTextLabel.text = row.busy ? nil : [self detailForRow:row];
	if (subtitled)
		cell.detailTextLabel.numberOfLines = row.detailLines;
	cell.textLabel.textColor = row.action && !row.enabled
		? [[TGTheme shared] groupedDisabledColour]
		: [self titleColourForTone:row.tone];
	cell.detailTextLabel.textColor = subtitled ? [self subtitleDetailColourForTone:row.detailTone] : [self detailColourForTone:row.tone];
	if (TGTableScreenHighlightsLinkWhite(self.screen, row.kind))
		cell.textLabel.highlightedTextColor = [UIColor whiteColor];
	cell.selectionStyle = TGTableScreenSelectionForRow(row) == TGTableScreenSelectionNone
		? UITableViewCellSelectionStyleNone
		: UITableViewCellSelectionStyleBlue;
	if (row.checked)
		cell.accessoryType = UITableViewCellAccessoryCheckmark;
	else if (row.accessoryAction)
		cell.accessoryType = UITableViewCellAccessoryDetailDisclosureButton;
	else
		cell.accessoryType = TGTableRowHasDisclosure(row.kind) || row.disclosed ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone;
	cell.accessoryView = nil;
	if (row.trailingText.length) {
		UILabel *trailing = [[UILabel alloc] initWithFrame:CGRectZero];
		trailing.backgroundColor = [UIColor clearColor];
		trailing.font = [UIFont systemFontOfSize:14];
		trailing.textColor = [[TGTheme shared] secondaryTextColour];
		trailing.text = row.trailingText;
		[trailing sizeToFit];
		cell.accessoryView = trailing;
	} else if (row.dismissAction) {
		cell.accessoryView = [self dismissAccessoryButton];
	} else if (row.unreadBadge > 0 && !row.checked) {
		cell.accessoryView = TGTableUnreadBadge(row.unreadBadge);
	}
	if (row.busy) {
		UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
		[spinner startAnimating];
		cell.accessoryView = spinner;
	}
	cell.imageView.image = row.kind == TGTableRowKindImage ? row.image : nil;
	if (avatared) {
		cell.imageView.contentMode = UIViewContentModeScaleAspectFill;
		cell.imageView.clipsToBounds = YES;
		cell.imageView.layer.cornerRadius = kContactAvatarCorner;
		cell.imageView.image = row.avatarIsChat
			? [self.rowAvatarLoader avatarForChatId:row.avatarChatId name:row.title]
			: [self.rowAvatarLoader avatarForUserId:row.avatarUserId name:row.title];
	}
	if (row.kind == TGTableRowKindSwitch) {
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.on = row.on;
		toggle.enabled = !row.disabled;
		[toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
	}
	if (row.markerAction) {
		UIButton *marker = [UIButton buttonWithType:UIButtonTypeCustom];
		marker.frame = CGRectMake(0, 0, kTGTableScreenMarkerSize, kTGTableScreenMarkerSize);
		marker.exclusiveTouch = YES;
		marker.adjustsImageWhenHighlighted = NO;
		[marker setImage:[UIImage imageNamed:@"ListCheck.png"] forState:UIControlStateNormal];
		marker.alpha = row.marked ? 1.0f : kTGTableScreenMarkerUnmarkedAlpha;
		[marker addTarget:self action:@selector(markerTapped:) forControlEvents:UIControlEventTouchUpInside];
		cell.accessoryView = marker;
	}
	if (row.kind == TGTableRowKindText) {
		UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, kTGTableScreenTextFieldWidth, 31)];
		field.text = row.textValue;
		field.placeholder = row.placeholder;
		field.secureTextEntry = row.secureText;
		field.keyboardType = row.numericText ? UIKeyboardTypeNumberPad : (row.emailText ? UIKeyboardTypeEmailAddress : UIKeyboardTypeDefault);
		field.returnKeyType = row.returnsToNext ? UIReturnKeyNext : UIReturnKeyDone;
		field.font = [UIFont systemFontOfSize:17];
		field.textColor = [self titleColourForTone:row.tone];
		field.delegate = self;
		field.enabled = !row.disabled;
		if (row.emailText || row.secureText || row.exactText || row.textSanitizer != TGTableTextSanitizerNone) {
			field.autocapitalizationType = UITextAutocapitalizationTypeNone;
			field.autocorrectionType = UITextAutocorrectionTypeNo;
		}
		[field addTarget:self action:@selector(textFieldChanged:) forControlEvents:UIControlEventEditingChanged];
		if (row.fillsRow) {
			CGFloat rowHeight = [self tableView:tableView heightForRowAtIndexPath:indexPath];
			CGFloat fieldX = kTGTableScreenRowInset;
			if (row.textPrefix.length) {
				UILabel *prefix = [[UILabel alloc] init];
				prefix.tag = kTGTableScreenPrefixTag;
				prefix.text = row.textPrefix;
				prefix.font = field.font;
				prefix.textColor = [[TGTheme shared] secondaryTextColour];
				prefix.backgroundColor = [UIColor clearColor];
				[prefix sizeToFit];
				prefix.frame = CGRectMake(kTGTableScreenRowInset, floor((rowHeight - prefix.frame.size.height) / 2),
										  prefix.frame.size.width, prefix.frame.size.height);
				[cell.contentView addSubview:prefix];
				fieldX = CGRectGetMaxX(prefix.frame);
			}
			CGFloat trailing = row.markerAction ? kTGTableScreenMarkerSpace : kTGTableScreenRowInset;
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

- (void)addTitleColumnToCell:(UITableViewCell *)cell row:(TGTableRow *)row field:(UITextField *)field tableView:(UITableView *)tableView {
	cell.textLabel.text = nil;
	CGFloat indent = row.removeControl && row.removeAction ? kTGTableScreenRemoveIndent : 0;

	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(4 + indent, 13, 62, 16)];
	label.tag = kTGTableScreenColumnTag;
	label.text = row.title;
	label.textAlignment = NSTextAlignmentRight;
	label.font = [UIFont boldSystemFontOfSize:13];
	label.textColor = [UIColor colorWithRed:0x5d / 255.0f green:0x70 / 255.0f blue:0x8f / 255.0f alpha:1.0f];
	label.backgroundColor = [UIColor clearColor];
	[cell.contentView addSubview:label];

	UIView *separator = [[UIView alloc] initWithFrame:CGRectMake(72 + indent, 0, 1, cell.contentView.bounds.size.height)];
	separator.tag = kTGTableScreenColumnTag;
	separator.autoresizingMask = UIViewAutoresizingFlexibleHeight;
	separator.backgroundColor = [[TGTheme shared] separatorColour];
	[cell.contentView addSubview:separator];

	field.font = [UIFont boldSystemFontOfSize:15];
	field.frame = CGRectMake(78 + indent, 11, tableView.bounds.size.width - 80 - indent, 20);
	field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[cell.contentView addSubview:field];

	if (row.removeControl && row.removeAction) {
		UIButton *minus = [UIButton buttonWithType:UIButtonTypeCustom];
		minus.tag = kTGTableScreenColumnTag;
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
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.displayAction)
		row.displayAction();
	TGTableSection *section = [self sectionAtIndex:indexPath.section];
	if (!section.hasMore || !section.loadMoreAction || self.tableRequestingMore)
		return;
	if (indexPath.row < (NSInteger)section.rows.count - kTGTableScreenLoadMoreThreshold)
		return;
	self.tableRequestingMore = YES;
	section.loadMoreAction();
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.endDisplayAction)
		row.endDisplayAction();
	if ([cell respondsToSelector:@selector(endDisplayingSlot)])
		[(id<TGTableSlotCell>)cell endDisplayingSlot];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
}

- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.accessoryAction)
		row.accessoryAction(indexPath);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	TGTableScreenSelection selection = TGTableScreenSelectionForRow(row);
	if (selection == TGTableScreenSelectionCopy)
		[self copyRow:row atIndexPath:indexPath];
	else if (selection == TGTableScreenSelectionRun)
		row.action();
	else if (selection == TGTableScreenSelectionChoose)
		[self chooseRow:row atIndexPath:indexPath];
}

- (void)chooseRow:(TGTableRow *)row atIndexPath:(NSIndexPath *)indexPath {
	NSMutableArray *actions = [NSMutableArray array];
	NSArray *options = row.choiceOptions;
	for (NSUInteger index = 0; index < options.count; index++) {
		TGTableOption *option = options[index];
		NSString *title = option.value == row.choiceCurrent ? [option.title stringByAppendingString:@" ✓"] : option.title;
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title
															   action:[NSString stringWithFormat:@"%lu", (unsigned long)index]]];
	}
	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
														   action:@"cancel"
															 type:TGActionSheetActionTypeCancel]];
	__weak typeof(self) weakSelf = self;
	self.tableChoiceSheet = [[TGActionSheet alloc] initWithTitle:row.title
													actions:actions
												actionBlock:^(__unused id target, NSString *action) {
		TGTableScreenController *strongSelf = weakSelf;
		if (strongSelf)
			strongSelf.tableChoiceSheet = nil;
		if (!strongSelf || [action isEqualToString:@"cancel"])
			return;
		TGTableOption *option = options[(NSUInteger)[action integerValue]];
		row.choose(option.value);
		[strongSelf refreshScreen];
	}
													 target:self];
	[self.tableChoiceSheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:indexPath] inView:self.tableView];
}

- (void)copyRow:(TGTableRow *)row atIndexPath:(NSIndexPath *)indexPath {
	[[UIPasteboard generalPasteboard] setString:TGTableScreenCopyLine(row.title, row.detail)];
	NSString *identifier = row.identifier;
	self.rowCopiedIdentifier = identifier;
	[self.tableView reloadRowsAtIndexPaths:@[ indexPath ] withRowAnimation:UITableViewRowAnimationNone];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(TGTableScreenCopiedIndicatorInterval() * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGTableScreenController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.rowCopiedIdentifier isEqualToString:identifier])
				return;
			strongSelf.rowCopiedIdentifier = nil;
			NSIndexPath *current = TGTableScreenIndexPathForIdentifier(strongSelf.screen, identifier);
			if (current)
				[strongSelf.tableView reloadRowsAtIndexPaths:@[ current ] withRowAnimation:UITableViewRowAnimationNone];
		});
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.removeControl)
		return NO;
	return row.removeAction != nil || [self sectionAtIndex:indexPath.section].removeAction != nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	NSString *title = row.removeAction ? row.removeTitle : [self sectionAtIndex:indexPath.section].removeTitle;
	NSCAssert(title.length, @"a row that can be removed names its swipe button");
	return title;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
	 forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (editingStyle != UITableViewCellEditingStyleDelete)
		return;
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.removeAction) {
		row.removeAction();
		return;
	}
	TGTableSection *section = [self sectionAtIndex:indexPath.section];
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
	TGTableSection *section = [self sectionAtIndex:sourceIndexPath.section];
	section.reorderAction((NSInteger)sourceIndexPath.row, (NSInteger)destinationIndexPath.row);
	[section moveRowFromIndex:(NSInteger)sourceIndexPath.row toIndex:(NSInteger)destinationIndexPath.row];
}

- (void)plateTapped:(UIButton *)sender {
	TGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:TGTableScreenCellContaining(sender)]];
	if (row.action && row.enabled)
		row.action();
}

- (void)switchChanged:(UISwitch *)toggle {
	TGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:TGTableScreenCellContaining(toggle)]];
	if (row.switchChanged)
		row.switchChanged(toggle.on);
}

- (void)markerTapped:(UIButton *)marker {
	TGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:TGTableScreenCellContaining(marker)]];
	if (row.markerAction)
		row.markerAction();
}

- (void)focusRequestedField {
	for (NSUInteger section = 0; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		for (NSUInteger index = 0; index < rows.count; index++) {
			if (((TGTableRow *)rows[index]).focusesOnShow) {
				[[self textFieldAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section]] becomeFirstResponder];
				return;
			}
		}
	}
}

- (UITextField *)textFieldAtIndexPath:(NSIndexPath *)indexPath {
	[self.tableView layoutIfNeeded];
	return TGTableScreenFieldInCell([self.tableView cellForRowAtIndexPath:indexPath]);
}

- (NSIndexPath *)textRowAfter:(NSIndexPath *)indexPath {
	if (!indexPath)
		return nil;
	for (NSUInteger section = (NSUInteger)indexPath.section; section < self.screen.sections.count; section++) {
		NSArray *rows = [self sectionAtIndex:(NSInteger)section].rows;
		NSUInteger start = section == (NSUInteger)indexPath.section ? (NSUInteger)indexPath.row + 1 : 0;
		for (NSUInteger index = start; index < rows.count; index++) {
			if (((TGTableRow *)rows[index]).kind == TGTableRowKindText)
				return [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
		}
	}
	return nil;
}

- (BOOL)textField:(UITextField *)field shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	TGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:TGTableScreenCellContaining(field)]];
	if (row.textLimit <= 0)
		return YES;
	NSString *current = field.text ?: @"";
	if (range.location > current.length)
		return NO;
	NSString *next = [current stringByReplacingCharactersInRange:range withString:string];
	return next.length <= (NSUInteger)row.textLimit;
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:TGTableScreenCellContaining(field)];
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.submitAction) {
		row.submitAction();
		return NO;
	}
	NSIndexPath *next = row.returnsToNext ? [self textRowAfter:indexPath] : nil;
	if (!next) {
		[field resignFirstResponder];
		return NO;
	}
	[self.tableView scrollToRowAtIndexPath:next atScrollPosition:UITableViewScrollPositionNone animated:NO];
	[[self textFieldAtIndexPath:next] becomeFirstResponder];
	return NO;
}

- (void)textFieldChanged:(UITextField *)field {
	TGTableRow *row = [self rowAtIndexPath:[self.tableView indexPathForCell:TGTableScreenCellContaining(field)]];
	if (row.textSanitizer != TGTableTextSanitizerNone) {
		NSString *clean = [TGTableRow sanitizedText:field.text ?: @"" sanitizer:row.textSanitizer];
		if (![clean isEqualToString:field.text])
			field.text = clean;
	}
	if (row.textChanged)
		row.textChanged(field.text);
	if (row.debounceAction)
		[self scheduleDebounceForRow:row];
}

- (void)textFieldDidBeginEditing:(UITextField *)field {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:TGTableScreenCellContaining(field)];
	if (!indexPath)
		return;
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.prefillText.length && !field.text.length) {
		field.text = row.prefillText;
		if (row.textChanged)
			row.textChanged(field.text);
	}
	if (row.focusAction)
		row.focusAction();
}

- (void)removeControlTapped:(UIButton *)sender {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:TGTableScreenCellContaining(sender)];
	if (!indexPath)
		return;
	TGTableRow *row = [self rowAtIndexPath:indexPath];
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
		[close setTitleColor:[[TGTheme shared] secondaryTextColour] forState:UIControlStateNormal];
	}
	close.accessibilityLabel = TGStr_Common_Close();
	[close addTarget:self action:@selector(dismissRowTapped:) forControlEvents:UIControlEventTouchUpInside];
	return close;
}

- (void)dismissRowTapped:(UIButton *)sender {
	NSIndexPath *indexPath = [self.tableView indexPathForCell:TGTableScreenCellContaining(sender)];
	if (!indexPath)
		return;
	TGTableRow *row = [self rowAtIndexPath:indexPath];
	if (row.dismissAction)
		row.dismissAction();
}

- (void)adoptEditedTextInScreen:(TGTableScreen *)screen {
	for (NSIndexPath *indexPath in self.tableView.indexPathsForVisibleRows) {
		UITextField *field = TGTableScreenFieldInCell([self.tableView cellForRowAtIndexPath:indexPath]);
		if (!field.isFirstResponder)
			continue;
		NSString *identifier = [self rowAtIndexPath:indexPath].identifier;
		for (TGTableSection *section in screen.sections) {
			for (TGTableRow *row in section.rows) {
				if ([row.identifier isEqualToString:identifier])
					row.textValue = field.text;
			}
		}
	}
}

- (void)scheduleDebounceForRow:(TGTableRow *)row {
	if (!self.tableDebounceGenerations)
		self.tableDebounceGenerations = [NSMutableDictionary dictionary];
	NSUInteger generation = [self.tableDebounceGenerations[row.identifier] unsignedIntegerValue] + 1;
	self.tableDebounceGenerations[row.identifier] = @(generation);
	__weak TGTableScreenController *weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(row.debounceDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		TGTableScreenController *controller = weakSelf;
		if (controller && [controller.tableDebounceGenerations[row.identifier] unsignedIntegerValue] == generation && row.debounceAction)
			row.debounceAction();
	});
}

@end
