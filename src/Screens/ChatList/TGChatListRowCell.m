#import "TGChatListRowCell.h"
#import "TGChatListRowData.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListHelpers.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

@interface TGChatListRowCell ()

- (void)describeWithUnread:(NSInteger)unread muted:(BOOL)muted;

@end

@implementation TGChatListRowCell

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGChatListRowData *data = (TGChatListRowData *)slotData;
	TGTheme *theme = [TGTheme shared];
	[self applyTextSize];

	self.chatId = data.chatId;
	self.backgroundColor = [theme listBackgroundColour];
	self.backgroundView.hidden = NO;
	self.accessoryType = UITableViewCellAccessoryNone;
	self.titleLabel.textColor = data.secretTitle ? TGSecretChatColour() : TGChatListTitleColour();
	self.previewLabel.textColor = data.previewTyping ? [theme typingColour]
		: (data.previewAccented ? TGChatListActionColour() : TGChatListMessageColour());
	self.dateLabel.textColor = [theme accentColour];
	self.onlineDot.layer.borderColor = [theme listBackgroundColour].CGColor;
	self.titleLabel.text = data.title;
	self.previewLabel.text = data.previewText;
	[self setDateText:data.dateText suffix:data.dateSuffix bold:data.dateBold];
	self.avatar.image = data.avatar;
	self.avatar.backgroundColor = [UIColor clearColor];

	self.authorLabel.text = data.authorText;
	self.authorLabel.hidden = !data.authorText.length;
	self.draftLabel.hidden = !data.draft;

	self.onlineDot.hidden = !data.online;
	self.tick.hidden = !data.outgoing || data.draft;
	if (!self.tick.hidden) {
		NSString *art = data.outgoingRead ? @"DialogListRead" : @"DialogListSent";
		self.tick.image = [UIImage imageNamed:[art stringByAppendingString:@".png"]];
		self.tick.highlightedImage = [UIImage imageNamed:[art stringByAppendingString:@"_Highlighted.png"]];
	} else {
		self.tick.image = nil;
		self.tick.highlightedImage = nil;
	}
	self.pendingIndicator.hidden = !(data.pending && !data.draft);
	self.errorBadge.hidden = !(data.failed && !data.draft);

	self.badge.text = data.unread > 0
		? (data.unread < 1000 ? [NSString stringWithFormat:@"%ld", (long)data.unread]
							  : [NSString stringWithFormat:@"%ldK", (long)(data.unread / 1000)])
		: @"";
	BOOL showsUnread = data.unread > 0 || data.markedUnread;
	self.badge.hidden = !showsUnread;
	self.badgeBackground.hidden = self.badge.hidden;
	self.mentionBadge.hidden = !data.mention;
	self.reactionBadge.hidden = !data.reaction;
	self.pin.hidden = !(data.pinned && !showsUnread && !data.mention && !data.reaction);
	if (!self.errorBadge.hidden) {
		self.badge.hidden = YES;
		self.badgeBackground.hidden = YES;
		self.mentionBadge.hidden = YES;
		self.reactionBadge.hidden = YES;
		self.pin.hidden = YES;
	}

	self.muteIcon.hidden = !data.muted;
	self.groupIcon.hidden = !data.group;
	self.premiumIcon.hidden = !data.premium;
	self.credibilityLabel.text = data.credibilityText;
	self.credibilityLabel.hidden = !data.credibilityText.length;
	self.credibilityLabel.textColor = data.credibilityWarning
		? [UIColor colorWithRed:0xC4 / 255.0f green:0x2B / 255.0f blue:0x1E / 255.0f alpha:1.0f]
		: [UIColor colorWithRed:0x33 / 255.0f green:0x7a / 255.0f blue:0xcc / 255.0f alpha:1.0f];
	self.folderTag.text = data.folderTagText;
	self.folderTag.backgroundColor = data.folderTagColour;
	self.folderTag.hidden = !data.folderTagText.length;

	if (data.multiSelecting)
		self.accessoryType = data.selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;

	[self describeWithUnread:data.unread muted:data.muted];

	__weak TGChatListViewController *weakController = data.controller;
	__weak TGChatListRowCell *weakCell = self;
	self.swipeKinds = data.swipeKinds;
	// The actions belong to the previous row's kinds, so they are dropped with them, as prepareForReuse does.
	self.swipeActions = nil;
	NSArray *swipeKinds = data.swipeKinds;
	TDChat *swipeChat = data.chat;
	// Titles are localized, so they are built here, when the row opens, and only for that row.
	self.onSwipeOpen = ^{
		TGChatListViewController *controller = weakController;
		[controller closeOpenSwipeCellAnimated:YES];
		weakCell.swipeActions = [controller swipeActionsForKinds:swipeKinds chat:swipeChat];
		controller.openSwipeCell = weakCell;
	};
	self.onSwipeAction = ^(NSString *kind) {
		[weakController runSwipeAction:kind forCell:weakCell];
	};
}

- (void)describeWithUnread:(NSInteger)unread muted:(BOOL)muted {
	NSMutableArray *parts = [NSMutableArray array];
	if (self.titleLabel.text.length)
		[parts addObject:self.titleLabel.text];
	if (!self.draftLabel.hidden)
		[parts addObject:TGStr_DialogList_Draft()];
	if (self.previewLabel.text.length)
		[parts addObject:self.previewLabel.text];
	if (self.dateLabel.text.length)
		[parts addObject:self.dateLabel.text];
	if (unread > 0)
		[parts addObject:TGStr_VoiceOver_Chat_UnreadMessages(unread)];
	if (muted)
		[parts addObject:TGStr_Notifications_ExceptionsMuted()];

	self.isAccessibilityElement = YES;
	self.accessibilityLabel = [parts componentsJoinedByString:@", "];
	self.accessibilityTraits = UIAccessibilityTraitButton;
}

@end
