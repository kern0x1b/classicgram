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

@implementation TGChatViewController (InteractionEvents)

- (void)interactionInfoChanged:(TGMessageInteractionInfoDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	NSNumber *messageId = @(payload.messageId);
	if (!messageId.longLongValue)
		return;

	NSArray *chips = payload.chips;
	self.reactionChips[messageId] = chips;
	[self.reactionChipsRequested removeObject:messageId];
	[self.chipsRowSizes removeObjectForKey:messageId];

	if (payload.views > 0)
		self.viewCounts[messageId] = @(payload.views);

	[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	[self setNeedsTableReload];
}

- (void)customReactionEmojiResolved {
	[self.reactionChipsRequested removeAllObjects];
	[self.chipsRowSizes removeAllObjects];
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId)
			continue;
		BOOL hasChips = self.reactionChips[messageId] || m.reactionChips.count;
		if (hasChips)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self setNeedsTableReload];
}

- (void)savedMessagesTagLabelsChanged {
	NSMutableArray *affected = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId && self.reactionChips[messageId])
			[affected addObject:messageId];
	}
	[self.reactionChips removeObjectsForKeys:affected];
	[self.chipsRowSizes removeObjectsForKeys:affected];
	[self.reactionChipsRequested removeAllObjects];
	for (NSNumber *messageId in affected)
		[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	[self fetchMissingReactionChips];
	[self setNeedsTableReload];
}

@end
