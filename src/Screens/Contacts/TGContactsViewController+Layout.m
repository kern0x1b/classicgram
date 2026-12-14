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

	self.emptyPlaceholder = [[UIView alloc] initWithFrame:
			CGRectMake(0, 0, background.bounds.size.width, 70)];
	self.emptyPlaceholder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	self.emptyPlaceholder.backgroundColor = [UIColor clearColor];
	self.emptyPlaceholder.hidden = YES;

	UIColor *placeholderColour = [[TGTheme shared] emptyStateColour];

	self.emptyTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.emptyTitleLabel.backgroundColor = [UIColor clearColor];
	self.emptyTitleLabel.font = [UIFont boldSystemFontOfSize:14];
	self.emptyTitleLabel.textColor = placeholderColour;
	self.emptyTitleLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyTitleLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.5f];
	self.emptyTitleLabel.shadowOffset = CGSizeMake(0, 1);
	[self.emptyPlaceholder addSubview:self.emptyTitleLabel];

	self.emptyHelpLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.emptyHelpLabel.backgroundColor = [UIColor clearColor];
	self.emptyHelpLabel.font = [UIFont systemFontOfSize:14];
	self.emptyHelpLabel.textColor = placeholderColour;
	self.emptyHelpLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyHelpLabel.numberOfLines = 0;
	self.emptyHelpLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.5f];
	self.emptyHelpLabel.shadowOffset = CGSizeMake(0, 1);
	[self.emptyPlaceholder addSubview:self.emptyHelpLabel];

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
	CGFloat helpWidth = MIN(260.0f, MAX(160.0f, width - 40.0f));

	self.emptyTitleLabel.text = TGStr_ChatList_Search_NoResults();
	CGSize titleSize = [self.emptyTitleLabel.text sizeWithFont:self.emptyTitleLabel.font];
	self.emptyTitleLabel.frame = CGRectMake(0, 0, width, titleSize.height);

	self.emptyHelpLabel.text = TGStr_Contacts_Search_NoResults();
	CGSize helpSize = [self.emptyHelpLabel.text sizeWithFont:self.emptyHelpLabel.font
										   constrainedToSize:CGSizeMake(helpWidth, 1000)
											   lineBreakMode:NSLineBreakByWordWrapping];
	self.emptyHelpLabel.frame = CGRectMake((CGFloat)(int)((width - helpWidth) / 2), 26,
		helpWidth, helpSize.height);

	self.tableView.scrollEnabled = noResults;
	CGFloat totalHeight = 26 + helpSize.height;
	UIView *host = self.emptyPlaceholder.superview;
	CGFloat hostHeight = host ? host.bounds.size.height : totalHeight;
	CGRect frame = self.emptyPlaceholder.frame;
	frame.size.height = totalHeight;
	frame.origin.y = (CGFloat)(int)((hostHeight - totalHeight) / 2) - 40;
	if (frame.origin.y < 0)
		frame.origin.y = 0;
	self.emptyPlaceholder.frame = frame;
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
	CGFloat iconTop = 0;
	CGFloat titleTop = 103;
	CGFloat subtitleTop = 154;

	CGSize iconSize = iconView.image ? iconView.image.size : CGSizeZero;
	CGFloat textLimit = MAX(200.0f, overlaySize.width - 55.0f);
	CGSize titleSize = [titleLabel sizeThatFits:CGSizeMake(MIN(420.0f, textLimit), 1000)];
	CGSize subtitleSize = [subtitleLabel sizeThatFits:
			CGSizeMake(MIN(340.0f, textLimit * 210.0f / 265.0f), 1000)];
	CGFloat blockHeight = subtitleTop + subtitleSize.height;
	CGSize buttonSize = CGSizeZero;
	if (allowButton) {
		CGSize buttonTextSize = [[allowButton titleForState:UIControlStateNormal]
			sizeWithFont:allowButton.titleLabel.font];
		buttonSize = CGSizeMake(buttonTextSize.width + 40, 40);
		blockHeight += 20 + buttonSize.height;
	}

	container.frame = CGRectMake(0, (CGFloat)(int)((overlaySize.height - blockHeight) / 2),
		overlaySize.width, blockHeight);
	CGFloat width = overlaySize.width;
	iconView.frame = CGRectMake((CGFloat)(int)((width - iconSize.width) / 2),
		iconTop, iconSize.width, iconSize.height);
	titleLabel.frame = CGRectMake((CGFloat)(int)((width - titleSize.width) / 2),
		titleTop, titleSize.width, titleSize.height);
	subtitleLabel.frame = CGRectMake((CGFloat)(int)((width - subtitleSize.width) / 2),
		subtitleTop, subtitleSize.width, subtitleSize.height);
	if (allowButton)
		allowButton.frame = CGRectMake((CGFloat)(int)((width - buttonSize.width) / 2),
			CGRectGetMaxY(subtitleLabel.frame) + 20, buttonSize.width, buttonSize.height);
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
