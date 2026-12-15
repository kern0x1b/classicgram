#import "TGClient+Messages.h"
#import "TDLib.h"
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

@implementation TGChatViewController (MapCards)

- (BOOL)messageCarriesMapCard:(TGMessagePresentation *)m {
	return m.location != nil;
}

- (UIImage *)mapCardFor:(TGMessagePresentation *)m {
	if (![self messageCarriesMapCard:m])
		return nil;
	NSNumber *key = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	UIImage *card = key ? self.maps[key] : nil;
	if (card)
		return card;
	card = TGChatMapCardForCoordinates(m.location.latitude, m.location.longitude,
		CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH));
	if (key && card)
		self.maps[key] = card;
	if (key)
		[self fetchMapTileFor:m key:key];
	return card;
}

- (void)invalidateMapCacheForMessage:(TGMessagePresentation *)message {
	if (message.message.content.kind != TDMessageContentKindMessageLiveLocation)
		return;
	NSNumber *key = [message.messageId isKindOfClass:NSNumber.class] ? message.messageId : nil;
	if (!key)
		return;
	[self.maps removeObjectForKey:key];
	[self.mapTilesRequested removeObject:key];
}

- (void)invalidateLinkPreviewForMessage:(TGMessagePresentation *)message {
	NSNumber *key = [message.messageId isKindOfClass:NSNumber.class] ? message.messageId : nil;
	if (!key)
		return;
	[self.linkPreviews removeObjectForKey:key];
	[self.linkPreviewsRequested removeObject:key];
}

- (void)fetchMapTileFor:(TGMessagePresentation *)m key:(NSNumber *)key {
	if (!self.mapTilesRequested)
		self.mapTilesRequested = [NSMutableSet set];
	if ([self.mapTilesRequested containsObject:key])
		return;
	[self.mapTilesRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGMessageService mapThumbnailForLatitude:m.location.latitude
						  longitude:m.location.longitude
							   zoom:16
							  width:(NSInteger)kMessageLayoutMapCardW
							 height:(NSInteger)kMessageLayoutMapCardH
							  scale:1
							 inChat:self.chatId
						 completion:^(TDFile *file, TDError *error) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf || error)
								 return;
							 [TGFileDownloadService downloadFile:file.identifier completion:^(NSString *path) {
								 if (!path.length)
									 return;
								 CGFloat cardPixels = MAX(kMessageLayoutMapCardW, kMessageLayoutMapCardH) * [UIScreen mainScreen].scale;
								 dispatch_async(TGImageDecodeQueue(), ^{
									 UIImage *tile = TGDecodeThumbnail(path, cardPixels);
									 if (!tile)
										 return;
									 UIImage *pinned = TGImageDrawnAtPointSize(tile, CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH));
									 UIImage *card = TGChatMapCardWithPin(pinned,CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH));
									 dispatch_async(dispatch_get_main_queue(), ^{
										 TGChatViewController *innerSelf = weakSelf;
										 if (!innerSelf)
											 return;
										 innerSelf.maps[key] = card;
										 [innerSelf setNeedsTableReload];
									 });
								 });
							 }];
						 }];
}

@end
