#import "TGMediaViewControllerInternal.h"
#import "TGTheme.h"
#import "TGViewRecycler.h"
#import "UIButton+TGScopeButtonStyle.h"

@implementation TGMediaViewController (Search)

- (void)buildScopeBar {
	CGRect scopeFrame = CGRectMake(0, 0, self.view.bounds.size.width, kMediaScopeHeight);
	UIImage *scopeBackground = [UIImage imageNamed:@"SearchBarScopeBarBackground.png"];
	if (scopeBackground) {
		UIImageView *barView = [[UIImageView alloc] initWithFrame:scopeFrame];
		barView.image = scopeBackground;
		barView.userInteractionEnabled = YES;
		self.scopeBar = barView;
	} else {
		self.scopeBar = [[UIView alloc] initWithFrame:scopeFrame];
		UIColor *scopeColour = [UIColor colorWithRed:0xc3 / 255.0f green:0xcb / 255.0f blue:0xd4 / 255.0f alpha:1.0f];
		self.scopeBar.backgroundColor = scopeColour;
		UIView *scopeLine = [[UIView alloc] initWithFrame:
				CGRectMake(0, kMediaScopeHeight - 1, scopeFrame.size.width, 1)];
		scopeLine.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		scopeLine.backgroundColor = [[TGTheme shared] separatorColour];
		[self.scopeBar addSubview:scopeLine];
	}
	self.scopeBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.scopeBar.clipsToBounds = YES;

	self.scopeButtons = [NSMutableArray array];
	NSArray *scopeTitles = TGMediaScopeTitles();
	for (NSInteger i = 0; i < scopeTitles.count; i++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.tag = (NSInteger)i;
		button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
		button.titleLabel.shadowOffset = CGSizeMake(0, -1);
		[button setTitle:scopeTitles[i] forState:UIControlStateNormal];
		[button tg_styleAsScopeButtonSelected:(i == self.scope)];
		[button addTarget:self action:@selector(scopeTapped:)
			forControlEvents:UIControlEventTouchDown];
		[self.scopeBar addSubview:button];
		[self.scopeButtons addObject:button];
	}
}

- (void)layoutScopeButtons {
	CGFloat width = self.view.bounds.size.width;
	NSInteger count = self.scopeButtons.count;
	if (width < 1 || count == 0)
		return;

	CGFloat available = width - 12;
	CGFloat each = (CGFloat)(int)(available / count);
	for (NSInteger i = 0; i < count; i++) {
		UIButton *button = self.scopeButtons[i];
		CGFloat buttonWidth = (i == count - 1) ? (available - each * (count - 1)) : each;
		button.frame = CGRectMake(6 + each * i,
			(CGFloat)(int)((kMediaScopeHeight - kMediaScopeButtonHeight) / 2),
			buttonWidth, kMediaScopeButtonHeight);
	}
}

- (void)scopeTapped:(UIButton *)button {
	if (button.tag == self.scope)
		return;

	self.scope = button.tag;
	for (UIButton *other in self.scopeButtons)
		[other tg_styleAsScopeButtonSelected:(other.tag == self.scope)];

	self.query = @"";
	self.typedQuery = @"";
	[self setSearchText:@""];
	[self.view endEditing:YES];
	self.dateIndicator.alpha = 0.0f;
	[self reloadFromStart];
	[self.tableView setContentOffset:CGPointZero animated:NO];
}

- (void)reloadFromStart {
	self.loadToken++;
	[self.items removeAllObjects];
	self.lastMessageId = 0;
	self.canLoadMore = YES;
	self.loadedOnce = NO;
	self.loading = NO;
	[self.recycler removeAllViews];
	[self refreshScreen];
	[self loadNextPage];
}

@end
