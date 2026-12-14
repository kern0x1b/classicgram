#import "TGClient+Messages.h"
#import "TGMessageLayoutBuilder.h"
#import "TDError.h"
#import "TGChatViewController.h"
#import "TGChatHistoryCache.h"
#import "TGChatViewControllerInternal.h"
#import "TGChatHistoryMerge.h"
#import "TGChatOpenAnchor.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGChatMessageText.h"
#import "TGMessageStamp.h"
#import "TGClient+Private.h"
#import "TGTheme.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatList.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGLinkPreviewView.h"
#import "TGLinkPreviewPresentation.h"
#import "TGReactionPickerView.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Files.h"
#import "TGClient+Reactions.h"
#import "TGClient+SecretChats.h"
#import "TGWebLinkService.h"
#import "TGClient+WebLinks.h"
#import "TGFileDownloadService.h"
#import "TGAccountManager.h"
#import "TGChatPositionKey.h"
#import "TGLiveLocationRehydration.h"
#import "TGLinkPreviewFetchDecision.h"
#import "TGChatUpgradeMarkerFilter.h"
#import "TGAnimatedStickerFormat.h"
#import "TGImageRender.h"
#import "TGChatOverlayLayout.h"
#import "TGChatMapArtwork.h"
#import "TGContactsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatViewController (FloatingControls)

- (void)centreEmptyPlate {
	if (!self.emptyPlate)
		return;
	CGRect history = self.table.frame;
	if (history.size.height < 1)
		return;
	self.emptyPlate.frame = TGChatEmptyPlateFrame(history, self.pinnedBannerInset);
}

- (void)updateEmptyState {
	BOOL wanted = (self.messages.count == 0);
	if (!wanted && !self.emptyPlate)
		return;

	if (!self.emptyPlate) {
		self.emptyPlate = [[UIView alloc] init];
		self.emptyPlate.backgroundColor = TGSystemPlateColour();
		self.emptyPlate.layer.cornerRadius = 10;
		self.emptyPlate.userInteractionEnabled = NO;
		self.emptyPlate.alpha = 0.0f;
		self.emptyPlate.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleRightMargin |
			UIViewAutoresizingFlexibleTopMargin |
			UIViewAutoresizingFlexibleBottomMargin;
		[self.view insertSubview:self.emptyPlate aboveSubview:self.wallpaperView];

		UIImage *glyph = [UIImage imageNamed:@"ConversationIconPlain.png"];
		if (!glyph)
			glyph = [TGIcons plainConversationGlyph];
		self.emptyGlyph = [[UIImageView alloc] initWithImage:glyph];
		self.emptyGlyph.frame = TGChatEmptyGlyphFrame(glyph.size);
		[self.emptyPlate addSubview:self.emptyGlyph];

		self.emptyLabel = [[UILabel alloc] init];
		self.emptyLabel.numberOfLines = 0;
		self.emptyLabel.lineBreakMode = NSLineBreakByWordWrapping;
		self.emptyLabel.textAlignment = NSTextAlignmentCenter;
		self.emptyLabel.font = [UIFont boldSystemFontOfSize:13];
		self.emptyLabel.textColor = [UIColor whiteColor];
		self.emptyLabel.backgroundColor = [UIColor clearColor];
		self.emptyLabel.userInteractionEnabled = NO;
		[self.emptyPlate addSubview:self.emptyLabel];
	}

	self.emptyLabel.text = self.chatSearchBar
		? TGStr_Conversation_SearchNoResults()
		: TGStr_Conversation_EmptyPlaceholder();
	CGSize fits = [self.emptyLabel sizeThatFits:CGSizeMake(kChatEmptyLabelMaxWidth, 1000)];
	self.emptyLabel.frame = TGChatEmptyLabelFrame(fits);
	[self centreEmptyPlate];

	BOOL shown = (!self.emptyPlate.hidden && self.emptyPlate.alpha > 0.01f);
	if (wanted == shown)
		return;
	if (wanted) {
		self.emptyPlate.hidden = NO;
		[UIView animateWithDuration:0.3 delay:0.0
							options:UIViewAnimationOptionBeginFromCurrentState
						 animations:^{ self.emptyPlate.alpha = 1.0f; }
						 completion:nil];
		return;
	}
	[UIView animateWithDuration:0.3 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ self.emptyPlate.alpha = 0.0f; }
		completion:^(BOOL finished) {
			if (finished && self.emptyPlate.alpha < 0.01f)
				self.emptyPlate.hidden = YES;
		}];
}

- (void)setFloatingButton:(UIButton *)button shown:(BOOL)shown {
	if (!button)
		return;
	BOOL onScreen = (!button.hidden && button.alpha > 0.01f);
	if (onScreen == shown)
		return;
	if (shown) {
		button.alpha = 0.0f;
		button.hidden = NO;
		[UIView animateWithDuration:0.3 delay:0.0
							options:UIViewAnimationOptionBeginFromCurrentState
						 animations:^{ button.alpha = 1.0f; }
						 completion:nil];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[UIView animateWithDuration:0.2 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ button.alpha = 0.0f; }
		completion:^(BOOL finished) {
			if (!finished || button.alpha > 0.01f)
				return;
			button.hidden = YES;
			[weakSelf layoutFloatingButtons];
		}];
}

- (void)layoutFloatingButtons {
	CGFloat stackBottom = TGChatFloatingStackBottom(CGRectGetMinY(self.inputBar.frame),
		self.composeBannerInset, self.actionBarInset);
	NSArray *column = @[ self.scrollDownButton ?: (id)[NSNull null],
		self.mentionButton ?: (id)[NSNull null],
		self.reactionButton ?: (id)[NSNull null] ];
	NSInteger shown = 0;
	for (id entry in column) {
		if (![entry isKindOfClass:UIButton.class])
			continue;
		UIButton *button = entry;
		if (button.hidden && button.alpha < 0.01f)
			continue;
		button.frame = TGChatFloatingButtonFrame(self.view.bounds.size.width, stackBottom, shown++);
		[self.view bringSubviewToFront:button];
	}
}

- (void)updateScrollDownButton {
	BOOL wanted = (self.messages.count > 0) &&
		(![self historyIsAtBottom] || [self historyStopsShortOfTheNewest]);

	if (!wanted && !self.scrollDownButton)
		return;

	if (!self.scrollDownButton) {
		self.scrollDownButton = [UIButton buttonWithType:UIButtonTypeCustom];

		[self.scrollDownButton setBackgroundImage:
				[TGIcons floatingPlateOfSide:kChatFloatingButtonSide chevron:YES pressed:NO]
										 forState:UIControlStateNormal];
		[self.scrollDownButton setBackgroundImage:
				[TGIcons floatingPlateOfSide:kChatFloatingButtonSide chevron:YES pressed:YES]
										 forState:UIControlStateHighlighted];
		self.scrollDownButton.showsTouchWhenHighlighted = NO;
		self.scrollDownButton.adjustsImageWhenHighlighted = NO;
		self.scrollDownButton.layer.shadowColor = [UIColor blackColor].CGColor;
		self.scrollDownButton.layer.shadowOffset = CGSizeMake(0, 1);
		self.scrollDownButton.layer.shadowRadius = 1.0f;
		self.scrollDownButton.layer.shadowOpacity = 0.25f;
		self.scrollDownButton.layer.shadowPath =
			[UIBezierPath bezierPathWithOvalInRect:
					CGRectMake(0, 0, kChatFloatingButtonSide, kChatFloatingButtonSide)]
				.CGPath;
		self.scrollDownButton.hidden = YES;
		self.scrollDownButton.alpha = 0.0f;
		self.scrollDownButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleTopMargin;
		[self.scrollDownButton addTarget:self action:@selector(scrollDownTapped)
						forControlEvents:UIControlEventTouchUpInside];
		[self.view addSubview:self.scrollDownButton];
	}
	[self setFloatingButton:self.scrollDownButton shown:wanted];
	[self updateScrollDownBadge:(wanted ? [self unreadMessagesStillBelow] : 0)];
	[self layoutFloatingButtons];
}

- (void)updateScrollDownBadge:(NSInteger)unread {
	if (unread <= 0) {
		self.scrollDownBadge.hidden = YES;
		return;
	}

	if (!self.scrollDownBadge) {
		self.scrollDownBadge = [[UILabel alloc] init];
		self.scrollDownBadge.font = [UIFont boldSystemFontOfSize:12];
		self.scrollDownBadge.textColor = [UIColor whiteColor];
		self.scrollDownBadge.textAlignment = NSTextAlignmentCenter;
		self.scrollDownBadge.backgroundColor = [[TGTheme shared] accentColour];
		self.scrollDownBadge.layer.cornerRadius = 9.0f;
		self.scrollDownBadge.clipsToBounds = YES;
		self.scrollDownBadge.userInteractionEnabled = NO;
		[self.scrollDownButton addSubview:self.scrollDownBadge];
	}

	self.scrollDownBadge.text = unread > 99 ? @"99+"
											: [NSString stringWithFormat:@"%ld", (long)unread];
	self.scrollDownBadge.frame = TGChatScrollDownBadgeFrame(
		[self.scrollDownBadge.text sizeWithFont:self.scrollDownBadge.font].width);
	self.scrollDownBadge.hidden = NO;
	[self.scrollDownButton bringSubviewToFront:self.scrollDownBadge];
}
@end
