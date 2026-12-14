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

@implementation TGChatViewController (MissingPreviews)

- (void)fetchMissingLinkPreviews {
	if (![TGPreferences secretChatLinkPreviewsEnabled] &&
		[TGContactsService isSecretChat:self.chatId])
		return;
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || m.isService)
			continue;
		if (![m.message.content.typeName isEqualToString:@"messageText"])
			continue;
		NSString *text = m.text;
		if (!TGLinkPreviewFetchCandidateText(text))
			continue;
		NSDictionary *linkPreviewOptions = m.linkPreviewOptions;
		if (TGLinkPreviewOptionsAreDisabled(linkPreviewOptions))
			continue;
		if (self.linkPreviews[messageId] ||
			[self.linkPreviewsRequested containsObject:messageId])
			continue;
		[self.linkPreviewsRequested addObject:messageId];

		NSDictionary *optionValues = TGLinkPreviewOptionValuesFromMessage(linkPreviewOptions);
		[TGWebLinkService linkPreviewForText:text
										 url:optionValues[TGLinkPreviewOptionURL]
							 forceSmallMedia:[optionValues[TGLinkPreviewOptionForceSmallMedia] boolValue]
							 forceLargeMedia:[optionValues[TGLinkPreviewOptionForceLargeMedia] boolValue]
							   showAboveText:[optionValues[TGLinkPreviewOptionShowAboveText] boolValue]
								  completion:^(TDLinkPreview *result, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || error != nil)
				return;
			TGLinkPreviewPresentation *preview = [TGLinkPreviewPresentation presentationWithLinkPreview:result];
			if (!preview.url.length)
				return;
			strongSelf.linkPreviews[messageId] = preview;
			NSNumber *photo = preview.photoFileId;
			if (photo && photo.integerValue != 0 &&
				!strongSelf.images[photo] && ![strongSelf.imagesRequested containsObject:photo]) {
				[strongSelf.imagesRequested addObject:photo];
				CGFloat limit = [strongSelf pictureDecodeLimit];
				[TGFileDownloadService downloadFile:photo.integerValue completion:^(NSString *path) {
					TGChatViewController *innerSelf = weakSelf;
					if (!path.length) {
						[innerSelf.imagesRequested removeObject:photo];
						return;
					}
					dispatch_async(TGImageDecodeQueue(), ^{
						UIImage *image = TGDecodeThumbnail(path, limit);
						dispatch_async(dispatch_get_main_queue(), ^{
							TGChatViewController *inner = weakSelf;
							if (!inner)
								return;
							if (!image) {
								[inner.imagesRequested removeObject:photo];
								return;
							}
							[inner storeImage:image forFile:photo];
							[inner tg_invalidateLayoutForMessageId:messageId.longLongValue];
							[inner setNeedsTableReload];
						});
					});
				}];
			}
			[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (TGLinkPreviewPresentation *)richPreviewFor:(TGMessagePresentation *)m {
	NSNumber *coverFileId = m.richCoverFileId;
	NSString *subtitle = m.richSubtitle;
	NSString *snippet = m.richSnippet;
	int64_t messageId = m.message.identifier;
	return [[TGLinkPreviewPresentation alloc]
		initWithURL:[NSString stringWithFormat:@"tg-rich-message:%lld", messageId]
		 displayUrl:nil
		   siteName:m.richKicker
			  title:m.richTitle.length ? m.richTitle : TGStr_Attachment_Article()
		   bodyText:subtitle.length ? [NSString stringWithFormat:@"%@\n%@", subtitle, snippet] : snippet
		photoFileId:coverFileId
	 hasInstantView:YES
	  hasLargeMedia:coverFileId != nil
	 showLargeMedia:YES
  showMediaAboveDescription:YES
	 showAboveText:NO];
}

- (TGLinkPreviewPresentation *)previewFor:(TGMessagePresentation *)m {
	if ([m.message.content.typeName isEqualToString:@"messageRichMessage"])
		return [self richPreviewFor:m];
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	return messageId ? self.linkPreviews[messageId] : nil;
}

- (void)fetchMissingRichMessageCovers {
	for (TGMessagePresentation *m in self.messages) {
		if (![m.message.content.typeName isEqualToString:@"messageRichMessage"])
			continue;
		NSNumber *photo = m.richCoverFileId;
		if (!photo || photo.integerValue == 0)
			continue;
		if (self.images[photo] || [self.imagesRequested containsObject:photo])
			continue;
		[self.imagesRequested addObject:photo];

		int64_t messageId = m.message.identifier;
		__weak typeof(self) weakSelf = self;
		CGFloat limit = [self pictureDecodeLimit];
		[TGFileDownloadService downloadFile:photo.integerValue completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!path.length) {
				[strongSelf.imagesRequested removeObject:photo];
				return;
			}
			dispatch_async(TGImageDecodeQueue(), ^{
				UIImage *image = TGDecodeThumbnail(path, limit);
				dispatch_async(dispatch_get_main_queue(), ^{
					TGChatViewController *innerSelf = weakSelf;
					if (!innerSelf)
						return;
					if (!image) {
						[innerSelf.imagesRequested removeObject:photo];
						return;
					}
					[innerSelf storeImage:image forFile:photo];
					[innerSelf tg_invalidateLayoutForMessageId:messageId];
					[innerSelf setNeedsTableReload];
				});
			});
		}];
	}
}

- (UIImage *)previewImageFor:(TGLinkPreviewPresentation *)preview {
	NSNumber *photo = preview.photoFileId;
	return photo ? self.images[photo] : nil;
}

- (CGSize)previewSizeFor:(TGMessagePresentation *)m {
	TGLinkPreviewPresentation *preview = [self previewFor:m];
	if (!preview)
		return CGSizeZero;

	return [TGLinkPreviewView sizeForPreview:preview
									   image:[self previewImageFor:preview]
									maxWidth:[self maxBubbleWidthFor:m] - 2 * kMessageLayoutPadH];
}

- (NSArray *)chipsFor:(TGMessagePresentation *)m {
	if (m.isService)
		return nil;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSArray *fresher = messageId ? self.reactionChips[messageId] : nil;
	if (fresher)
		return [TGClient resolvedChips:fresher];
	return [TGClient resolvedChips:m.reactionChips];
}

- (CGSize)chipsRowSizeFor:(TGMessagePresentation *)m {
	NSArray *chips = [self chipsFor:m];
	if (!chips.count)
		return CGSizeZero;

	CGFloat maxW = [self maxBubbleWidthFor:m] - 2 * kMessageLayoutPadH;
	CGFloat floorW = [TGReactionChipsView rowHeight] * 2;
	if (maxW < floorW)
		maxW = floorW;

	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSArray *cached = messageId ? self.chipsRowSizes[messageId] : nil;
	if (cached.count == 2 && fabs([cached[0] floatValue] - maxW) < 0.5f)
		return [cached[1] CGSizeValue];

	CGSize size = [TGReactionChipsView sizeForChips:chips width:maxW];
	if (size.width < 1 || size.height < 1)
		return CGSizeZero;
	if (messageId)
		self.chipsRowSizes[messageId] = @[ @(maxW), [NSValue valueWithCGSize:size] ];
	return size;
}

- (void)fetchMissingReactionChips {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || !m.reactions.length)
			continue;
		if (m.reactionChips.count)
			continue;
		if (self.reactionChips[messageId] ||
			[self.reactionChipsRequested containsObject:messageId])
			continue;
		[self.reactionChipsRequested addObject:messageId];

		[TGMessageService reactionChipsForMessage:messageId.longLongValue
											inChat:self.chatId
										completion:^(NSArray *chips) {
											TGChatViewController *strongSelf = weakSelf;
											if (!strongSelf || !chips.count)
												return;
											strongSelf.reactionChips[messageId] = chips;
											[strongSelf.chipsRowSizes removeObjectForKey:messageId];
											[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
											[strongSelf setNeedsTableReload];
										}];
	}
}

@end
