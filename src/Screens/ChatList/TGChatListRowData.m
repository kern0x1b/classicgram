#import "TGChatListRowData.h"
#import "TGChatListRowCell.h"

static BOOL TGChatListRowValueIsEqual(id first, id second) {
	return first == second || [first isEqual:second];
}

@implementation TGChatListRowData

+ (instancetype)dataWithModel:(TGChatListRowData *)model {
	return model;
}

- (Class)slotCellClass {
	return [TGChatListRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGChatListRowData class]])
		return NO;
	TGChatListRowData *other = (TGChatListRowData *)data;
	// The swipe titles depend on the chat only through TGChatIsGroup (carried by `group`) and on swipeKinds.
	return self.chatId == other.chatId
		&& TGChatListRowValueIsEqual(self.headerKind, other.headerKind)
		&& TGChatListRowValueIsEqual(self.title, other.title)
		&& self.secretTitle == other.secretTitle
		&& TGChatListRowValueIsEqual(self.dateText, other.dateText)
		&& TGChatListRowValueIsEqual(self.dateSuffix, other.dateSuffix)
		&& self.dateBold == other.dateBold
		&& TGChatListRowValueIsEqual(self.previewText, other.previewText)
		&& self.previewAccented == other.previewAccented
		&& self.previewTyping == other.previewTyping
		&& TGChatListRowValueIsEqual(self.authorText, other.authorText)
		&& self.draft == other.draft
		&& self.unread == other.unread
		&& self.markedUnread == other.markedUnread
		&& self.mention == other.mention
		&& self.reaction == other.reaction
		&& self.pinned == other.pinned
		&& self.online == other.online
		&& self.outgoing == other.outgoing
		&& self.outgoingRead == other.outgoingRead
		&& self.pending == other.pending
		&& self.failed == other.failed
		&& self.muted == other.muted
		&& self.group == other.group
		&& self.premium == other.premium
		&& TGChatListRowValueIsEqual(self.credibilityText, other.credibilityText)
		&& self.credibilityWarning == other.credibilityWarning
		&& TGChatListRowValueIsEqual(self.folderTagText, other.folderTagText)
		&& TGChatListRowValueIsEqual(self.folderTagColour, other.folderTagColour)
		&& TGChatListRowValueIsEqual(self.avatar, other.avatar)
		&& self.multiSelecting == other.multiSelecting
		&& self.selected == other.selected
		&& TGChatListRowValueIsEqual(self.swipeKinds, other.swipeKinds);
}

@end
