#import "TGClient+Messages.h"
#import "TDLib.h"
#import "TGOpenTiming.h"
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
#import "TGLaunchTiming.h"
#import "TGPerfLogging.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Files.h"
#import "TGClient+Reactions.h"
#import "TGClient+SecretChats.h"
#import "TGWebLinkService.h"
#import "TGClient+WebLinks.h"
#import "TGFileDownloadService.h"
#import "TGAccountManager.h"
#import "TGChatPositionKey.h"
#import "TGLiveLocationService.h"
#import "TGLinkPreviewFetchDecision.h"
#import "TGChatUpgradeMarkerFilter.h"
#import "TGAnimatedStickerFormat.h"
#import "TGImageRender.h"
#import "TGChatOverlayLayout.h"
#import "TGChatMapArtwork.h"
#import "TGContactsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatViewController (MessageFacts)

- (NSString *)quoteTextFor:(TGMessagePresentation *)m {
	NSNumber *replyId = [m.replyId isKindOfClass:NSNumber.class] ? m.replyId : nil;
	NSDictionary *fetched = replyId ? self.quotes[replyId] : nil;
	BOOL missing = replyId && [self.quotesMissing containsObject:replyId];
	return TGQuoteBodyTextFor(m, fetched, missing);
}

- (NSString *)quoteAuthorFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return nil;
	return TGQuoteAuthorText(m, self.quotes[replyId]);
}

- (NSString *)quoteDisplayTextFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	NSDictionary *original = replyId ? self.quotes[replyId] : nil;
	BOOL missing = replyId && [self.quotesMissing containsObject:replyId];
	return TGQuoteDisplayText(m, original, missing);
}

- (NSArray *)quoteEntitiesFor:(TGMessagePresentation *)m {
	NSString *fragment = m.replyText;
	if (!fragment.length)
		return nil;
	NSArray *entities = TGMessageReplyEntities(m.message);
	return entities.count ? entities : nil;
}

- (BOOL)quoteIsVideoNoteFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return NO;
	NSDictionary *original = self.quotes[replyId];
	return [original[@"kind"] isEqualToString:@"messageVideoNote"];
}

- (UIImage *)quoteThumbnailFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return nil;
	NSDictionary *original = self.quotes[replyId];
	if (!original)
		return nil;
	NSString *kind = [original[@"kind"] isKindOfClass:NSString.class]
		? original[@"kind"]
		: nil;
	if ([kind isEqualToString:@"messageSticker"] ||
		[kind isEqualToString:@"messageAnimatedEmoji"])
		return nil;
	NSNumber *fileId = [TGMessageMedia mediaOf:TGMessageModel(original)].thumbnailFileId;
	UIImage *loaded = fileId ? self.images[fileId] : nil;
	return loaded ?: [self minithumbnailImageFor:[TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()]];
}

- (NSString *)viewCountTextFor:(TGMessagePresentation *)m {
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSNumber *fresherViews = messageId ? self.viewCounts[messageId] : nil;
	long long views = fresherViews ? fresherViews.longLongValue : m.message.interactionInfo.viewCount;
	return views > 0 ? TGMessageCompactCountText(views) : nil;
}

- (BOOL)messageBurnsOnOpening:(TGMessagePresentation *)m {
	return TGMessageBurnsOnOpening(m);
}

@end
