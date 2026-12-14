#import "TGContactsViewControllerInternal.h"
#import "TGListBackground.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGHexColour.h"

@implementation TGContactsViewController (Layout)

- (void)buildOverscrollView {
	UIView *overscroll = [[UIView alloc] initWithFrame:
			CGRectMake(0, -500, self.tableView.bounds.size.width, 500)];
	overscroll.backgroundColor = TGColourFromHex(0xe4e9f0);
	overscroll.opaque = YES;
	overscroll.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[self.tableView addSubview:overscroll];
}

- (void)buildTableBackground {
	UIView *background = [[UIView alloc] initWithFrame:self.tableView.bounds];
	background.backgroundColor = [[TGTheme shared] listBackgroundColour];
	background.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.backgroundView = background;

	self.emptyPlaceholder = [[TGEmptyStateView alloc] initWithFrame:
			CGRectMake(0, 0, background.bounds.size.width, 70)];
	self.emptyPlaceholder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	self.emptyPlaceholder.hidden = YES;

	[background addSubview:self.emptyPlaceholder];
}

- (void)updateEmptyState {
	if (!self.emptyPlaceholder)
		return;
	NSString *query = [self.searchQuery
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	BOOL searching = query.length && self.filteredUsers;
	BOOL noResults = searching && !self.filteredUsers.count;
	if (!noResults) {
		self.emptyPlaceholder.hidden = YES;
		self.tableView.scrollEnabled = YES;
		return;
	}

	CGFloat width = self.emptyPlaceholder.bounds.size.width;
	self.emptyPlaceholder.titleLabel.text = TGStr_ChatList_Search_NoResults();
	self.emptyPlaceholder.bodyLabel.text = TGStr_Contacts_Search_NoResults();

	self.tableView.scrollEnabled = noResults;
	UIView *host = self.emptyPlaceholder.superview;
	CGRect bounds = host ? host.bounds : self.emptyPlaceholder.bounds;
	bounds.origin.y -= 40;
	[self.emptyPlaceholder centerInBounds:bounds width:width];
	self.emptyPlaceholder.hidden = NO;
}

- (void)layoutPhonebookAccessOverlay {
	if (!self.phonebookAccessOverlay)
		return;
	UIView *container = [self.phonebookAccessOverlay viewWithTag:100];
	UIImageView *iconView = (UIImageView *)[self.phonebookAccessOverlay viewWithTag:200];
	UILabel *titleLabel = (UILabel *)[self.phonebookAccessOverlay viewWithTag:300];
	UILabel *subtitleLabel = (UILabel *)[self.phonebookAccessOverlay viewWithTag:400];
	UIButton *allowButton = (UIButton *)[self.phonebookAccessOverlay viewWithTag:500];

	CGSize overlaySize = self.phonebookAccessOverlay.bounds.size;
	container.frame = CGRectMake((CGFloat)(int)((overlaySize.width - 40) / 2),
		(CGFloat)(int)((overlaySize.height - 4) / 2), 40, 4);
	CGFloat containerWidth = container.frame.size.width;
	CGFloat additionalOffset = ([UIScreen mainScreen].bounds.size.height > 480.5f) ? -20 : -15;

	CGSize iconSize = iconView.image ? iconView.image.size : CGSizeZero;
	iconView.frame = CGRectMake((CGFloat)(int)((containerWidth - iconSize.width) / 2),
		-113 + additionalOffset, iconSize.width, iconSize.height);

	CGFloat textLimit = MAX(200.0f, overlaySize.width - 55.0f);
	CGSize titleSize = [titleLabel sizeThatFits:CGSizeMake(MIN(420.0f, textLimit), 1000)];
	titleLabel.frame = CGRectMake((CGFloat)(int)((containerWidth - titleSize.width) / 2),
		-10 + additionalOffset, titleSize.width, titleSize.height);

	CGSize subtitleSize = [subtitleLabel sizeThatFits:
			CGSizeMake(MIN(340.0f, textLimit * 210.0f / 265.0f), 1000)];
	subtitleLabel.frame = CGRectMake((CGFloat)(int)((containerWidth - subtitleSize.width) / 2),
		41 + additionalOffset, subtitleSize.width, subtitleSize.height);

	if (allowButton) {
		CGSize buttonTextSize = [[allowButton titleForState:UIControlStateNormal]
			sizeWithFont:allowButton.titleLabel.font];
		CGFloat buttonWidth = buttonTextSize.width + 40;
		allowButton.frame = CGRectMake((CGFloat)(int)((containerWidth - buttonWidth) / 2),
			CGRectGetMaxY(subtitleLabel.frame) + 20, buttonWidth, 40);
	}
}

- (UILabel *)buildPhonebookAccessSubtitleLabelAskingForAccess:(BOOL)askingForAccess {
	CGFloat bodySize = ([UIScreen mainScreen].scale > 1.5f) ? 14.5f : 15.0f;
	NSString *body = askingForAccess
		? TGStr_Contacts_PermissionsText()
		: TGStr_Contacts_AccessDeniedText();
	UILabel *subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	subtitleLabel.tag = 400;
	subtitleLabel.backgroundColor = [UIColor clearColor];
	subtitleLabel.font = [UIFont boldSystemFontOfSize:bodySize];
	subtitleLabel.textColor = TGColourFromHex(0x697487);
	subtitleLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.3f];
	subtitleLabel.shadowOffset = CGSizeMake(0, 1);
	subtitleLabel.numberOfLines = 0;
	subtitleLabel.textAlignment = NSTextAlignmentCenter;
	if (!askingForAccess && [UILabel instancesRespondToSelector:@selector(setAttributedText:)]) {
		NSMutableAttributedString *text = [[NSMutableAttributedString alloc]
			initWithString:body
				attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:bodySize],
					NSForegroundColorAttributeName : TGColourFromHex(0x697487)}];
		NSRange range = [body rangeOfString:@"ON"];
		if (range.length)
			[text addAttribute:NSFontAttributeName
						 value:[UIFont boldSystemFontOfSize:bodySize]
						 range:range];
		subtitleLabel.attributedText = text;
	} else {
		subtitleLabel.text = body;
	}
	return subtitleLabel;
}

- (UIView *)buildPhonebookAccessOverlayAskingForAccess:(BOOL)askingForAccess {
	UIView *overlay = [[UIView alloc] initWithFrame:self.view.bounds];
	overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	overlay.backgroundColor = TGGroupedListBackground();

	UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
	container.tag = 100;
	container.backgroundColor = [UIColor clearColor];
	container.clipsToBounds = NO;
	container.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	[overlay addSubview:container];

	UIImageView *iconView = [[UIImageView alloc] initWithImage:
			[UIImage imageNamed:@"ContactsIcon"]];
	iconView.tag = 200;
	[container addSubview:iconView];

	UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	titleLabel.tag = 300;
	titleLabel.backgroundColor = [UIColor clearColor];
	titleLabel.font = [UIFont boldSystemFontOfSize:17];
	titleLabel.textColor = TGColourFromHex(0x697487);
	titleLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.3f];
	titleLabel.shadowOffset = CGSizeMake(0, 1);
	titleLabel.numberOfLines = 0;
	titleLabel.textAlignment = NSTextAlignmentCenter;
	titleLabel.text = askingForAccess
		? TGStr_Contacts_PermissionsTitle()
		: TGStr_Contacts_AccessDeniedError();
	[container addSubview:titleLabel];

	[container addSubview:[self buildPhonebookAccessSubtitleLabelAskingForAccess:askingForAccess]];

	if (askingForAccess) {
		UIButton *allow = [UIButton buttonWithType:UIButtonTypeCustom];
		allow.tag = 500;
		[allow setTitle:TGStr_Contacts_PermissionsAllow() forState:UIControlStateNormal];
		[allow setTitleColor:TGColourFromHex(0x2f99c9) forState:UIControlStateNormal];
		allow.titleLabel.font = [UIFont boldSystemFontOfSize:16];
		[allow addTarget:self action:@selector(requestPhonebookAccess) forControlEvents:UIControlEventTouchUpInside];
		[container addSubview:allow];
	}

	return overlay;
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (self.phonebookAccessOverlay) {
		self.phonebookAccessOverlay.frame = CGRectMake(self.tableView.contentOffset.x,
			self.tableView.contentOffset.y,
			self.tableView.bounds.size.width, self.tableView.bounds.size.height);
		[self layoutPhonebookAccessOverlay];
	}
}

@end
