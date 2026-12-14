extern UIColor *TGActiveChatThemeAccentColour(int64_t chatId);

#import "TGClient+ChatManagement.h"
#import "TDLib.h"
#import "TGReactionModels.h"
#import "TGClient+UserStatus.h"
#import "TGSenderNameColour.h"
#import "TGDurationText.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGPreferences.h"
#import "TGRichText.h"
#import "TGEmoji.h"
#import "TGCustomEmojiImageSource.h"
#import "TGPerfLogging.h"
#import "TGCacheTrim.h"
#import "TGLinkPreviewPresentation.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGChatLayoutBridge.h"
#import "TGChatPresenter.h"
#import "TGChatLayoutContext.h"
#import "TGMessageItem.h"
#import "TGBubbleCellCatalogue.h"
#import "TGEmoji.h"
#import "TGMessageItemBuilder.h"
#import "TGMessageStamp.h"
#import "TGChatRowText.h"
#import "TGChatMessageText.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGMessagePresentation.h"
#import "TGMessageLayoutBuilder+Private.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGIcons.h"
#import "TGChatMessageLayout.h"
#import "TGClient+ChatList.h"
#import "TGClient+Reactions.h"
#import "TGMessageRowCell.h"
#import "TGAnimatedStickerFormat.h"
#import "TGSettingsService.h"
#import "TGContactsService.h"
#import "TGChatService.h"
#import "TGMessageService.h"
#import "TGMessageBubbleRules.h"
#import "TGRichTextMessagePalette.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGReactionPickerView.h"
#import "TGChatLayoutMetrics.h"

@implementation TGChatViewController (LayoutBridge)

static TGChatLayoutMetrics *TGChatLayoutSystemMetrics(void) {
	static TGChatLayoutMetrics *metrics = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		metrics = [[TGChatLayoutMetrics alloc]
			initWithBubbleCornerRadius:[TGTheme shared].bubbleCornerRadius
					 bubbleBorderWidth:[TGTheme shared].bubbleBorderWidth
							checksSize:[TGIcons messageChecksRead:YES white:NO].size
					 reactionRowHeight:[TGReactionChipsView rowHeight]
						   measureText:^CGSize(NSString *text, UIFont *font, CGSize limit,
							   NSLineBreakMode mode, NSInteger maxLines) {
							   return TGEmojiTextSize(text, font, limit, mode, maxLines);
						   }];
	});
	return metrics;
}

- (TGChatLayoutContext *)tg_buildLayoutContext {
	CGFloat width = self.table ? self.table.bounds.size.width : 0;
	if (width < 1)
		width = self.view.bounds.size.width;
	return [[TGChatLayoutContext alloc]
		initWithTableWidth:width
			  baseFontSize:TGMessageBaseFontSize()
			   screenScale:[UIScreen mainScreen].scale
				   isGroup:self.group
			  isWideLayout:TGChatIsPad()
			   isSelecting:self.selecting
				generation:self.layoutContextGeneration
				   metrics:TGChatLayoutSystemMetrics()];
}

- (void)tg_captureLayoutContextInputs {
	self.layoutContextWidth = self.table ? self.table.bounds.size.width : self.view.bounds.size.width;
	self.layoutContextFontSize = TGMessageBaseFontSize();
	self.layoutContextIsGroup = self.group;
	self.layoutContextIsWide = TGChatIsPad();
	self.layoutContextIsSelecting = self.selecting;
}

- (void)tg_refreshLayoutContextIfNeeded {
	CGFloat width = self.table ? self.table.bounds.size.width : self.view.bounds.size.width;
	CGFloat fontSize = TGMessageBaseFontSize();
	BOOL isWide = TGChatIsPad();
	BOOL isSelecting = self.selecting;
	BOOL isGroup = self.group;

	BOOL changed = fabs(width - self.layoutContextWidth) > 0.5f ||
		fabs(fontSize - self.layoutContextFontSize) > 0.01f ||
		isGroup != self.layoutContextIsGroup ||
		isWide != self.layoutContextIsWide ||
		isSelecting != self.layoutContextIsSelecting;
	if (!changed)
		return;

	self.layoutContextGeneration++;
	self.layoutBridge.context = [self tg_buildLayoutContext];
	[self tg_captureLayoutContextInputs];
}

- (TGMessageItemResolvedInputs *)tg_resolvedInputsForMessage:(TGMessagePresentation *)presented
													   atRow:(NSInteger)row
												sideRevision:(uint32_t)sideRevision {
	TDMessage *typed = presented.message;
	TGMessagePresentation *m = presented;
	TGMessageItemResolvedInputs *resolved = [[TGMessageItemResolvedInputs alloc] init];

	BOOL mine = typed.isOutgoing;
	int64_t senderId = TGMessageSenderUserId(typed);
	int64_t senderChatId = TGMessageSenderChatId(typed);
	BOOL isChannelPost = typed.isChannelPost;
	resolved.senderChatId = senderChatId;

	if (self.group && !mine) {
		resolved.senderDisplayName = (senderChatId != 0 && !isChannelPost)
			? [TGChatService cachedTitleForChatId:senderChatId]
			: [TGContactsService nameForUserId:senderId];
	} else {
		resolved.senderDisplayName = nil;
	}

	NSString *forwardFrom = m.forwardFrom;
	if (forwardFrom.length) {
		int64_t originChat = m.forwardChatId;
		NSString *originTitle = originChat ? [TGChatService cachedTitleForChatId:originChat] : nil;
		NSString *from = originTitle.length ? originTitle : forwardFrom;
		resolved.forwardDisplayName = from;

		if (self.chatId == [TGSettingsService savedMessagesChatId]) {
			resolved.forwardAvatarUserId = m.forwardUserId;
			resolved.forwardAvatarChatId = m.forwardChatId;
		}
	}
	resolved.forwardOriginIsReachable = [self forwardOriginIsReachable:m];

	int64_t viaBotId = typed.viaBotUserId;
	if (viaBotId != 0) {
		NSString *viaBotUsername = [TGContactsService usernameForUserId:viaBotId];
		resolved.viaBotDisplayName = viaBotUsername.length
			? [@"@" stringByAppendingString:viaBotUsername]
			: nil;
	}

	resolved.bodyText = [self bubbleTextFor:m];
	resolved.stampText = TGMessageStampText(m.message);
	resolved.viewCountText = [self viewCountTextFor:m];

	NSString *quoted = [self quoteTextFor:m];
	if (quoted) {
		NSString *quoteBody = [self quoteDisplayTextFor:m];
		if (m.replyIsFragment && quoteBody.length)
			quoteBody = [NSString stringWithFormat:@"“%@”", quoteBody];
		resolved.quoteBodyText = quoteBody;
		resolved.quoteAuthorText = [self quoteAuthorFor:m] ?: TGStr_Notification_Reply();
		resolved.quoteThumbnailSize = [self quoteThumbnailFor:m] ? CGSizeMake(32, 32) : CGSizeZero;

		CGFloat quoteTextX = kMessageLayoutPadH + (resolved.quoteThumbnailSize.width > 0 ? 45 : 8);
		CGFloat quoteW = MAX([self maxBubbleWidthFor:m] - quoteTextX - kMessageLayoutPadH, 40);
		resolved.quoteRichLayout = [self quoteLayoutFor:m text:quoteBody width:quoteW];
	}

	resolved.serviceLineText = m.isService ? [self serviceLineFor:m] : nil;

	NSNumber *messageIdNumber = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSArray *fresherChips = messageIdNumber ? self.reactionChips[messageIdNumber] : nil;
	NSArray *ownChips = m.reactionChips;
	resolved.reactionChips = fresherChips ?: ownChips;
	resolved.reactionRowSize = [self chipsRowSizeFor:m];

	resolved.linkPreview = [self previewFor:m];
	if (resolved.linkPreview) {
		NSNumber *photoFileId = resolved.linkPreview.photoFileId;
		UIImage *shown = photoFileId ? self.images[photoFileId] : nil;
		resolved.linkPreviewImageSize = shown ? shown.size : CGSizeZero;
	}

	resolved.pictureSize = [self imageSizeForRow:row];
	resolved.bodyRichLayout = [self bodyLayoutFor:m mosaic:CGSizeZero picture:resolved.pictureSize];
	resolved.pictureLoadFailed = [self pictureFailedFor:m] && ![self imageFor:m];
	resolved.mediaBadgeText = TGMediaBadgeTextForMessage(m, [self fileStateFor:m]);

	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	if (media.fileId && media.isAnimatedSticker)
		resolved.lottiePath = self.lottiePaths[media.fileId];

	NSString *rowKind = m.kind;
	BOOL isContactRow = [rowKind isEqualToString:@"messageContact"];
	BOOL isAudioRow = [rowKind isEqualToString:@"messageAudio"];
	if (isContactRow || isAudioRow || [rowKind isEqualToString:@"messageDocument"]) {
		NSDictionary *state = [self fileStateFor:m];
		resolved.fileShowsThumbnail = [self fileCellShowsThumbnailFor:m];
		resolved.fileTileSide = [self fileCellTileSideFor:m];
		resolved.fileCaptionText = [self fileCaptionFor:m];
		if (isContactRow) {
			resolved.fileTitleText = [self contactNameFor:m];
			resolved.fileMetaText = [self contactPhoneFor:m];
		} else if (isAudioRow) {
			TGAudioMetadata *tags = [self audioTagsFor:m];
			resolved.fileTitleText = [self audioTitleFor:m tags:tags];
			resolved.fileMetaText = [self audioArtistFor:m tags:tags state:state];
			resolved.audioClockTemplate = [self audioClockTemplateFor:m];
			CGFloat tileSide = resolved.fileTileSide;
			UIImage *cover = [TGAudioMetadata artworkTileOfSide:tileSide cornerRadius:4 scrim:NO forMetadata:tags];
			resolved.fileHasCoverArt = (cover != nil);
		} else {
			resolved.fileTitleText = [self fileTitleFor:m];
			resolved.fileMetaText = [self fileSubtitleFor:m state:state];
		}
	}

	if ([rowKind isEqualToString:@"messageVoiceNote"]) {
		resolved.voiceDurationText = [self clockTextForSeconds:[TGMessageMedia mediaOf:m.message].duration];
		resolved.transcriptText = [self transcriptFor:m];
	}

	if ([rowKind isEqualToString:@"messageVideoNote"])
		resolved.roundNoteDurationText = [self clockTextForSeconds:[TGMessageMedia mediaOf:m.message].duration];

	NSArray *album = [self albumAtRow:row];
	if (album.count > 1) {
		NSDictionary *mosaic = [self mosaicForRow:row];
		NSArray *frames = mosaic[@"frames"];
		resolved.mosaicSize = mosaic ? [mosaic[@"size"] CGSizeValue] : CGSizeZero;
		resolved.mosaicTileFrames = frames;
		NSMutableArray *positions = [NSMutableArray arrayWithCapacity:frames.count];
		for (NSInteger i = 0; i < frames.count; i++)
			[positions addObject:@(i)];
		resolved.mosaicTilePositions = positions;

		TGMessagePresentation *caption = [self albumCaptionMessageAtRow:row];
		resolved.bodyText = caption ? [self bubbleTextFor:caption] : nil;
		resolved.bodyRichLayout = caption
			? [self bodyLayoutFor:caption mosaic:resolved.mosaicSize picture:CGSizeZero]
			: nil;
	}

	if ([m.message.content isKindOfClass:TDMessageCall.class] || [m.message.content isKindOfClass:TDMessageGroupCall.class]) {
		NSString *title = m.callTitle.length ? m.callTitle : [self textOf:m];
		NSInteger seconds = m.callDuration;
		NSString *length = seconds > 0 ? TGDurationText(seconds) : nil;
		NSString *stamp = TGMessageStampText(m.message);
		resolved.callTitleText = title;
		resolved.callDetailText = length.length
			? [NSString stringWithFormat:@"%@, %@", stamp, length]
			: stamp;
	}

	if ([m.message.content isKindOfClass:TDMessagePoll.class]) {
		resolved.pollQuestionText = TGMessagePoll(m).question.text ?: TGStr_Watch_Message_Poll();
		resolved.pollSubtitleText = [self pollSubtitleFor:m];
	}

	if ([m.message.content isKindOfClass:TDMessageChecklist.class])
		resolved.checklistTitleText = m.checklistTitle;

	switch ([self sendStateForMessage:m]) {
		case TGChatSendStatePending:
			resolved.sendState = TGMessageSendStatePending;
			break;
		case TGChatSendStateFailed:
			resolved.sendState = TGMessageSendStateFailed;
			break;
		case TGChatSendStateSent:
			resolved.sendState = TGMessageSendStateSent;
			break;
	}

	resolved.opensNewDay = [self rowOpensNewDay:row];
	resolved.carriesUnreadBand = (row == [self unreadDividerRow]);
	long long readTo = [TGMessageService lastReadOutgoingMessageInChat:self.chatId];
	long long thisId = m.message.identifier;
	resolved.deliveryWasRead = thisId != 0 && readTo >= thisId;
	resolved.dayText = resolved.opensNewDay ? [self dayStringForMessage:m] : nil;

	resolved.sideRevision = sideRevision;

	return resolved;
}

- (TGMessageItem *)tg_itemForRow:(NSInteger)row cellKind:(TGBubbleCellKind)cellKind {
	TGMessagePresentation *m = [self messageAtRow:row];
	if (!m)
		return nil;

	TGMessagePresentation *presented = m;
	int64_t messageId = presented.message.identifier;
	uint32_t sideRevision = [self.presenter sideRevisionForMessageId:messageId];

	NSArray *cached = self.stableMessageEntries[@(messageId)];
	if (cached && cached[0] == m && [cached[1] unsignedIntValue] == sideRevision &&
		[cached[3] integerValue] == cellKind)
		return cached[2];

	TGMessageItemResolvedInputs *resolved = [self tg_resolvedInputsForMessage:presented atRow:row sideRevision:sideRevision];

	TGMessageItem *item = [TGMessageItemBuilder
		itemFromPresentation:presented
					  chatId:self.chatId
				 cellKind:cellKind
				   cellClass:[TGBubbleCellCatalogue cellClassForKind:cellKind]
				albumMembers:@[]
					resolved:resolved];
	self.stableMessageEntries[@(messageId)] = @[ m, @(sideRevision), item, @(cellKind) ];
	return item;
}

- (void)tg_rebuildLayoutBridgeItems {
	[self.layoutBridge removeAllItems];
	NSInteger count = [self displayRowCount];
	for (NSInteger row = 0; row < count; row++) {
		NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
		TGBubbleCellKind cellKind = [self bubbleCellKindAtIndexPath:path];
		TGMessageItem *item = [self tg_itemForRow:row cellKind:cellKind];
		if (item)
			[self.layoutBridge setItem:item forRow:row];
	}
}

- (void)tg_invalidateLayoutForMessageId:(int64_t)messageId {
	NSNumber *key = @(messageId);
	[self.stableMessageEntries removeObjectForKey:key];
	[self.layoutBridge invalidateMessageId:messageId];

	NSNumber *row = self.rowByMessageId[key];
	if (!row)
		return;
	NSIndexPath *path = [NSIndexPath indexPathForRow:row.integerValue inSection:0];
	TGBubbleCellKind cellKind = [self bubbleCellKindAtIndexPath:path];
	TGMessageItem *item = [self tg_itemForRow:row.integerValue cellKind:cellKind];
	if (item)
		[self.layoutBridge setItem:item forRow:row.integerValue];
}

- (void)attachInteractionsToRowCell:(TGMessageRowCell *)cell {
	if ([cell conformsToProtocol:@protocol(TGReplySwipeCell)])
		[self attachReplySwipeToRowCell:(UITableViewCell<TGReplySwipeCell> *)cell];
	[self attachPeerGesturesToRowCell:cell];
}

- (void)resetRowCellSwipeIfNeeded:(TGMessageRowCell *)cell {
	if (![cell conformsToProtocol:@protocol(TGReplySwipeCell)])
		return;
	UITableViewCell<TGReplySwipeCell> *swipeCell = (UITableViewCell<TGReplySwipeCell> *)cell;
	if (swipeCell != self.swipingCell)
		[self resetReplySwipeOnCell:swipeCell];
}

- (void)tg_invalidateLayoutForRepliesToMessageId:(int64_t)originId {
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *replyId = m.replyId;
		NSNumber *pinnedId = TGMessagePinnedTargetId(m);
		BOOL referencesOrigin = (replyId && replyId.longLongValue == originId) ||
			(pinnedId && pinnedId.longLongValue == originId);
		if (!referencesOrigin)
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
}

- (void)tg_invalidateLayoutForSenderNameArrived:(int64_t)userId {
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId)
			continue;

		BOOL ownSenderMatches = TGMessageSenderUserId(m) == userId;
		BOOL viaBotMatches = m.message.viaBotUserId == userId;

		BOOL quotedSenderMatches = NO;
		NSNumber *replyId = m.replyId;
		if (replyId) {
			NSDictionary *original = self.quotes[replyId];
			quotedSenderMatches = original &&
				TGMessageSenderUserId(original) == userId;
		}

		if (ownSenderMatches || viaBotMatches || quotedSenderMatches)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
}

- (void)jumpToQuoteAtRow:(NSInteger)row {
	if (self.selecting)
		return;
	TGMessagePresentation *m = [self messageAtRow:row];
	NSNumber *replyTo = m.replyId;
	if (!replyTo)
		return;

	int64_t replyChatId = m.replyChatId;
	if (replyChatId && replyChatId != self.chatId) {
		NSString *cachedTitle = [TGChatService cachedTitleForChatId:replyChatId];
		NSString *title = cachedTitle.length ? cachedTitle : m.replyAuthor;
		[self openForwardOriginChat:replyChatId title:title message:replyTo.longLongValue];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[self jumpToMessageId:replyTo.longLongValue inCurrentChatNotFound:^{
		[weakSelf showAlertTitle:@"" message:TGStr_Conversation_MessageDoesntExist()];
	}];
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
		didTapPart:(TGBubbleCellPart)part
			 atRow:(NSInteger)row {
	switch (part) {
		case TGBubbleCellPartQuote:
			[self jumpToQuoteAtRow:row];
			return;
		case TGBubbleCellPartForwardJump:
			[self openForwardOriginForRow:row];
			return;
		case TGBubbleCellPartDayPlate: {
			TGMessagePresentation *m = [self messageAtRow:row];
			[self openDayCalendarAroundDate:m.message.date fromRow:row];
			return;
		}
		case TGBubbleCellPartComments:
			[self openCommentsForRow:row];
			return;
		case TGBubbleCellPartPollRetract:
			[self retractPollVoteForRow:row];
			return;
		case TGBubbleCellPartPollAdd:
			[self promptAddPollOptionForRow:row];
			return;
		case TGBubbleCellPartChecklistAdd:
			[self promptAddChecklistTaskForRow:row];
			return;
		case TGBubbleCellPartBubble:
		case TGBubbleCellPartAvatar:
		case TGBubbleCellPartSender:
		case TGBubbleCellPartTail:
		case TGBubbleCellPartLinkPreview:
		case TGBubbleCellPartSignature:
		case TGBubbleCellPartMediaBadge:
		case TGBubbleCellPartFileStatus:
		case TGBubbleCellPartRetryDisc:
		case TGBubbleCellPartPlay:
		case TGBubbleCellPartSelectionCheck:
		case TGBubbleCellPartAlbumTile:
		case TGBubbleCellPartPollOption:
		case TGBubbleCellPartChecklistTask:
		case TGBubbleCellPartCall:
			return;
	}
}

- (NSString *)bubbleCell:(TGMessageRowCell *)__unused cell
	 unreadBandTextAtRow:(NSInteger)__unused row {
	return TGStr_Conversation_UnreadMessages();
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
	didTapReactionEmoji:(NSString *)__unused emoji
				  atRow:(NSInteger)__unused row {
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
	didTapAlbumTileAtIndex:(NSUInteger)index
					 atRow:(NSInteger)row {
	NSArray *album = [self albumAtRow:row];
	if (index >= album.count)
		return;
	TGMessagePresentation *m = album[index];
	if ([self revealMediaSpoilerIfActiveForMessage:m row:row])
		return;
	[self showGalleryForMessage:m];
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
	didTapChecklistTaskAtIndex:(NSUInteger)index
						 atRow:(NSInteger)row {
	[self toggleChecklistTaskAtIndex:index atRow:row];
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
	didLongPressChecklistTaskAtIndex:(NSUInteger)index
							 atRow:(NSInteger)row {
	[self showChecklistTaskMenuAtIndex:index atRow:row];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	[self tg_refreshLayoutContextIfNeeded];
	return [self.layoutBridge heightForRow:indexPath.row];
}

- (TGMessagePresentation *)albumCaptionMessageAtRow:(NSInteger)row {
	for (TGMessagePresentation *member in [self albumAtRow:row])
		if ([[self textOf:member] length])
			return member;
	return nil;
}

UIColor *TGMessageDateColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:0x23 / 255.0f
								 green:0x2d / 255.0f
								  blue:0x37 / 255.0f
								 alpha:1.0f];
	return colour;
}

UIColor *TGSenderColour(int64_t userId) {
	NSInteger rgb = TGSenderNameRgb([TGContactsService cachedAccentRgbForSenderId:userId], userId);
	return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0f
						   green:((rgb >> 8) & 0xff) / 255.0f
							blue:(rgb & 0xff) / 255.0f
						   alpha:1.0f];
}

- (BOOL)forwardOriginIsReachable:(TGMessagePresentation *)m {
	TGMessageForwardOriginFacts facts = {
		.hasForwardFrom = m.forwardFrom.length > 0,
		.originHidden = [m.message.forwardInfo.origin isKindOfClass:TDMessageOriginHiddenUser.class],
		.originChannel = [m.message.forwardInfo.origin isKindOfClass:TDMessageOriginChannel.class],
		.hasForwardUser = m.forwardUserId != 0,
		.hasForwardChat = m.forwardChatId != 0,
		.hasForwardMessage = m.forwardMessageId != 0,
	};
	return TGMessageForwardOriginIsReachable(facts);
}

- (BOOL)rowCarriesForwardAvatar:(TGMessagePresentation *)m {
	TGMessageForwardAvatarFacts facts = {
		.hasForwardFrom = m.forwardFrom.length > 0,
		.inSavedMessages = self.chatId == [TGSettingsService savedMessagesChatId],
		.hasForwardUser = m.forwardUserId != 0,
		.hasForwardChat = m.forwardChatId != 0,
	};
	return TGMessageRowCarriesForwardAvatar(facts);
}

- (CGFloat)maxBubbleWidthFor:(TGMessagePresentation *)m {
	BOOL outgoing = m.message.isOutgoing;
	BOOL senderNameKnown = NO;
	if (!outgoing && self.group) {
		int64_t senderChatId = TGMessageSenderChatId(m);
		BOOL isChannelPost = m.message.isChannelPost;
		NSString *senderName = (senderChatId != 0 && !isChannelPost)
			? [TGChatService cachedTitleForChatId:senderChatId]
			: [TGContactsService nameForUserId:TGMessageSenderUserId(m)];
		senderNameKnown = senderName.length > 0;
	}
	BOOL indented = TGMessageBubbleIndented(outgoing, self.group, senderNameKnown,
		[self rowCarriesForwardAvatar:m]);
	TGMessageBubbleWidthInputs inputs = {
		outgoing,
		indented,
		[self forwardOriginIsReachable:m],
		[self viewCountTextFor:m],
		TGMessageStampText(m.message),
	};
	return TGMessageLayoutMaxBubbleWidthFor(inputs, [self tg_buildLayoutContext]);
}

- (NSInteger)largeEmojiCountFor:(TGMessagePresentation *)m {
	TGMessageLargeEmojiInputs inputs = {
		.enabled = [TGPreferences stickersLargeEmojiEnabled],
		.plainText = [m.message.content isKindOfClass:TDMessageText.class] || [self animatedEmojiWithoutSticker:m],
		.service = m.isService,
		.quoted = [self quoteTextFor:m] != nil,
		.forwarded = m.forwardFrom.length > 0,
		.previewed = [self previewSizeFor:m].height > 0,
	};
	return TGMessageLayoutLargeEmojiCount([self textOf:m], inputs);
}

- (UIFont *)bodyFontFor:(TGMessagePresentation *)m {
	NSInteger emoji = [self largeEmojiCountFor:m];
	if (emoji > 0)
		return [UIFont systemFontOfSize:TGMessageLayoutLargeEmojiFontSize(emoji)];
	if ([m.kind isEqualToString:@"messageDice"] && ![self messageIsSticker:m])
		return [UIFont systemFontOfSize:TGMessageLayoutLargeEmojiFontSize(1)];
	return [UIFont systemFontOfSize:TGMessageBaseFontSize()];
}

static TGMessageBubbleTextFacts TGBubbleTextFactsFor(TGChatViewController *controller, TGMessagePresentation *m) {
	TGMessageBubbleTextFacts facts = {
		.burnLabel = TGBurnLabelText(m).length > 0,
		.sticker = [controller messageIsSticker:m],
		.location = [m.message.content isKindOfClass:TDMessageLocation.class],
		.liveLocation = [m.message.content isKindOfClass:TDMessageLiveLocation.class],
		.liveCountdown = TGLiveLocationLineText(m).length > 0,
	};
	return facts;
}

- (NSString *)bubbleTextFor:(TGMessagePresentation *)m {
	NSString *burn = TGBurnLabelText(m);
	if (burn.length)
		return burn;
	TGMessageBubbleTextFacts facts = TGBubbleTextFactsFor(self, m);
	if (TGMessageBubbleTextIsHidden(facts))
		return nil;
	if (facts.liveLocation && facts.liveCountdown) {
		NSString *countdown = TGLiveLocationLineText(m);
		NSString *caption = [self textOf:m];
		return [NSString stringWithFormat:@"%@\n%@",
			caption.length ? caption : TGStr_Message_LiveLocation(), countdown];
	}
	NSString *withFactCheck = TGAppendingFactCheck([self textOf:m], m, NULL);
	return TGAppendingSuggestedPost(withFactCheck, m, NULL);
}

- (BOOL)bubbleTextUsesPlainMessageText:(TGMessagePresentation *)m {
	return TGMessageBubbleTextIsPlainMessage(TGBubbleTextFactsFor(self, m));
}

- (NSArray<TDTextEntity *> *)entitiesOf:(TGMessagePresentation *)m {
	if ([self messageBurnsOnOpening:m])
		return nil;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (messageId && self.aiSummaries[messageId])
		return nil;
	if (messageId && self.translations[messageId])
		return self.translationEntities[messageId];
	NSArray *entities = TGMessageTextEntities(m.message, m.text);
	NSArray *base = entities.count ? entities : nil;

	if (![self bubbleTextUsesPlainMessageText:m])
		return base;

	NSRange quoteRange;
	NSString *withFactCheck = TGAppendingFactCheck([self textOf:m], m, &quoteRange);
	NSRange postRange;
	TGAppendingSuggestedPost(withFactCheck, m, &postRange);

	if (quoteRange.location == NSNotFound && postRange.location == NSNotFound)
		return base;

	NSMutableArray<TDTextEntity *> *out = base ? [base mutableCopy] : [NSMutableArray array];
	if (quoteRange.location != NSNotFound) {
		[out addObject:TGTypedEntityMake(quoteRange.location, quoteRange.length,
			[[TDTextEntityTypeBlockQuote alloc] init])];
		NSInteger factCheckStart = quoteRange.location
			+ (NSInteger)[[NSString stringWithFormat:@"%@\n", TGStr_Message_FactCheck()] length];
		NSArray *factCheckEntities = TGMessageFactCheckEntities(m.message);
		[out addObjectsFromArray:TGShiftedTypedEntities(factCheckEntities, factCheckStart)];
	}
	if (postRange.location != NSNotFound) {
		[out addObject:TGTypedEntityMake(postRange.location, postRange.length,
			[[TDTextEntityTypeBlockQuote alloc] init])];
	}
	return out;
}

- (TGRichTextPalette *)bodyPaletteFor:(TGMessagePresentation *)m {
	UIColor *accent = TGActiveChatThemeAccentColour(self.chatId) ?: [[TGTheme shared] accentColour];
	return TGRichTextMessageBodyPalette([self bodyFontFor:m], TGMessageBodyColour(),
		TGMessageLinkColour(), accent);
}

- (CGFloat)bodyMaxWidthFor:(TGMessagePresentation *)m mosaic:(CGSize)mosaic picture:(CGSize)picture {
	return TGMessageLayoutBodyMaxWidth([self maxBubbleWidthFor:m],
		TGMessageItemBuilderKind(m.kind, m.restrictionReason, m.isService), mosaic, picture);
}

- (TGRichTextLayout *)bodyLayoutFor:(TGMessagePresentation *)m mosaic:(CGSize)mosaic picture:(CGSize)picture {
	NSArray *entities = [self entitiesOf:m];
	if (!entities.count)
		return nil;
	NSString *text = [self bubbleTextFor:m];
	if (!text.length)
		return nil;

	CGFloat maxW = [self bodyMaxWidthFor:m mosaic:mosaic picture:picture];
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	BOOL revealed = messageId && [self.revealedSpoilers containsObject:messageId];
	NSSet *expanded = messageId ? self.expandedQuotes[messageId] : nil;
	NSString *key = [NSString stringWithFormat:@"%@|%.0f|%.1f|%d|%lu|%lu",
		messageId ?: @0, maxW, TGMessageBaseFontSize(), revealed ? 1 : 0,
		(unsigned long)expanded.count, (unsigned long)text.hash];

	NSArray *cached = messageId ? self.bodyLayouts[messageId] : nil;
	if (cached.count == 2 && [cached[0] isEqualToString:key])
		return cached[1];

	NSAttributedString *styled = TGRichTextBuild(text, entities,
		[self bodyPaletteFor:m], revealed);
	NSTextAlignment alignment = TGTextIsRightToLeft(text) ? NSTextAlignmentRight : NSTextAlignmentLeft;
	TGRichTextLayout *layout = [TGRichTextLayout
		layoutWithText:styled
				 width:maxW
			  maxLines:0
			 alignment:alignment
		expandedBlocks:expanded emojiSource:[TGCustomEmojiImageSource new]
				glyphs:TGEmojiSystemGlyphs()];
	if (messageId && layout) {
		[self.bodyLayoutOrder removeObject:messageId];
		[self.bodyLayoutOrder addObject:messageId];
		NSArray *stale = TGCacheTrimKeys(self.bodyLayoutOrder, 200, 150);
		if (stale.count) {
			[self.bodyLayouts removeObjectsForKeys:stale];
			[self.bodyLayoutOrder removeObjectsInArray:stale];
			if (TGPerfLogging())
				NSLog(@"PERF cachetrim bodyLayouts dropped=%lu left=%lu",
					(unsigned long)stale.count, (unsigned long)self.bodyLayouts.count);
		}
		self.bodyLayouts[messageId] = @[ key, layout ];
	}
	return layout;
}

@end
