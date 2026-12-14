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

@implementation TGChatViewController (MissingContent)

- (void)resolveUnknownSenders {
	__weak typeof(self) weakSelf = self;
	NSMutableSet *wanted = [NSMutableSet set];
	for (TGMessagePresentation *m in self.messages) {
		int64_t sender = TGMessageSenderUserId(m);
		if (sender != 0 && ![TGContactsService nameForUserId:sender])
			[wanted addObject:@(sender)];

		int64_t viaBotId = m.message.viaBotUserId;
		if (viaBotId != 0 && ![TGContactsService usernameForUserId:viaBotId])
			[wanted addObject:@(viaBotId)];
	}

	for (NSNumber *uid in wanted) {
		[TGContactsService ensureUserName:uid.longLongValue completion:^{
			[weakSelf tg_invalidateLayoutForSenderNameArrived:uid.longLongValue];
			[weakSelf setNeedsTableReload];
		}];
	}
}

- (void)resolveUnknownForwardOrigins {
	__weak typeof(self) weakSelf = self;
	NSMutableSet *wanted = [NSMutableSet set];
	for (TGMessagePresentation *m in self.messages) {
		int64_t forwardChatId = m.forwardChatId;
		if (forwardChatId != 0 && ![TGChatService cachedTitleForChatId:forwardChatId].length)
			[wanted addObject:@(forwardChatId)];
	}

	for (NSNumber *originChatId in wanted) {
		[TGChatService titleForChatId:originChatId.longLongValue completion:^(NSString *title, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || !title.length)
				return;
			for (TGMessagePresentation *m in strongSelf.messages) {
				if (m.forwardChatId != originChatId.longLongValue)
					continue;
				NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
				if (messageId)
					[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			}
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (void)fetchMissingQuotes {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *replyId = m.replyId;
		if (replyId && !(m.replyText.length || self.quotes[replyId] ||
				[self.quotesRequested containsObject:replyId])) {
			[self.quotesRequested addObject:replyId];

			int64_t replyChatId = m.replyChatId;
			if (!replyChatId)
				replyChatId = self.chatId;

			[TGMessageService messageWithId:replyId.longLongValue
									  inChat:replyChatId
								  completion:^(TGMessagePresentation *presented) {
									  NSDictionary *original = presented.flat;
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  if (!original) {
										  [strongSelf.quotesMissing addObject:replyId];
										  [strongSelf tg_invalidateLayoutForRepliesToMessageId:replyId.longLongValue];
										  [strongSelf.table reloadData];
										  return;
									  }
									  strongSelf.quotes[replyId] = original;
									  [strongSelf tg_invalidateLayoutForRepliesToMessageId:replyId.longLongValue];
									  [strongSelf setNeedsTableReload];
									  [strongSelf setNeedsFetchMissingImages];
								  }];
		}

		NSNumber *pinnedId = TGMessagePinnedTargetId(m);
		if (!pinnedId || ![pinnedId longLongValue] || self.quotes[pinnedId] ||
				[self.quotesRequested containsObject:pinnedId])
			continue;
		[self.quotesRequested addObject:pinnedId];

		[TGMessageService messageWithId:pinnedId.longLongValue
								  inChat:self.chatId
							  completion:^(TGMessagePresentation *presented) {
								  NSDictionary *original = presented.flat;
								  TGChatViewController *strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  if (!original) {
									  [strongSelf.quotesMissing addObject:pinnedId];
									  [strongSelf tg_invalidateLayoutForRepliesToMessageId:pinnedId.longLongValue];
									  [strongSelf.table reloadData];
									  return;
								  }
								  strongSelf.quotes[pinnedId] = original;
								  [strongSelf tg_invalidateLayoutForRepliesToMessageId:pinnedId.longLongValue];
								  [strongSelf setNeedsTableReload];
							  }];
	}
}

- (void)fetchMissingVoiceFiles {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		if (m.kind != TDMessageContentKindMessageVoiceNote)
			continue;
		NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
		if (!docId)
			continue;
		NSDictionary *state = [self fileStateFor:m];
		if ([state[@"local"] boolValue] || [state[@"active"] boolValue])
			continue;
		if ([self.voiceFilesRequested containsObject:docId])
			continue;
		[self.voiceFilesRequested addObject:docId];

		[TGFileDownloadService downloadFile:docId.longLongValue completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.voiceFilesRequested removeObject:docId];
			NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
			if (path.length && messageId)
				[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (void)fetchMissingImages {
	__weak typeof(self) weakSelf = self;
	[self fetchMissingReactionChips];
	[self fetchMissingLinkPreviews];
	[self fetchMissingRichMessageCovers];

	for (TGMessagePresentation *m in self.messages) {
		TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
		if (!media.isAnimatedSticker)
			continue;
		NSNumber *docId = media.fileId;
		if (!docId || self.lottiePaths[docId])
			continue;
		if ([self.imagesRequested containsObject:docId])
			continue;
		[self.imagesRequested addObject:docId];

		[TGFileDownloadService downloadFile:[docId longLongValue] completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || !path)
				return;
			strongSelf.lottiePaths[docId] = path;
			int64_t messageId = m.message.identifier;
			if (messageId)
				[strongSelf tg_invalidateLayoutForMessageId:messageId];
			[strongSelf setNeedsTableReloadKeepingBottom];
		}];
	}

	self.photoWindow = NSMakeRange(NSNotFound, 0);
	[self fetchVisiblePictures];
}

@end
