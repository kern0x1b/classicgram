#import "TGClient+UpdateHandling.h"
#import "TDLib.h"
#import "TGCustomEmojiImageSource.h"
#import "TGBubbleReuseIdentifier.h"
#import "TGDurationText.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Private.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGEmoji.h"
#import "TGMusicPlayer.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGAudioMetadata.h"
#import "TGMessageLayoutBuilder+Private.h"
#import "TGStringTruncation.h"
#import "TGServiceLine.h"
#import "TGWallpaperRevertEligibility.h"
#import "TGChatRowText.h"
#import "TGDateUtils.h"
#import "TGChatOpenAnchor.h"
#import "TGAnimatedStickerFormat.h"
#import "TGFileDownloadService.h"

extern UIColor *TGActiveChatThemeAccentColour(int64_t chatId);

@implementation TGChatViewController (Table)

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return [self displayRowCount];
}

- (TGMessagePresentation *)pinnedTargetFor:(TGMessagePresentation *)m {
	NSNumber *targetId = TGMessagePinnedTargetId(m);
	if (!targetId)
		targetId = m.replyId;
	if (!targetId || ![targetId longLongValue])
		return nil;
	NSDictionary *fetched = self.quotes[targetId];
	if (fetched)
		return [TGMessagePresentation presentationOfFlat:fetched context:TGCurrentFlattenContext()];
	if ([self.quotesMissing containsObject:targetId])
		return nil;
	NSInteger loadedRow = [self rowForMessageId:[targetId longLongValue]];
	if (loadedRow == NSNotFound)
		return nil;
	for (TGMessagePresentation *candidate in [self messagesAtRow:loadedRow])
		if ([candidate.messageId isKindOfClass:NSNumber.class] &&
			[candidate.messageId longLongValue] == [targetId longLongValue])
			return candidate;
	return nil;
}

- (NSNumber *)wallpaperRevertTargetFor:(TGMessagePresentation *)m {
	return TGWallpaperRevertTarget(m, self.chatBackgroundId);
}

- (NSString *)pinnedDescriptorFor:(TGMessagePresentation *)target {
	return TGPinnedDescriptor(target);
}

- (NSString *)pinnedNoticeFor:(TGMessagePresentation *)m {
	if (m.message.content.kind != TDMessageContentKindMessagePinMessage)
		return nil;
	TGMessagePresentation *target = [self pinnedTargetFor:m];
	if (!target)
		return nil;
	NSString *who = m.serviceActor.length
		? m.serviceActor
		: TGStr_Community_Request_UnknownRequester();
	return TGComposePinnedNotice(who, [self pinnedDescriptorFor:target]);
}

- (NSString *)serviceLineFor:(TGMessagePresentation *)m {
	NSString *pinned = [self pinnedNoticeFor:m];
	if (pinned.length)
		return pinned;

	NSString *who = m.serviceActor;
	NSString *body = [self textOf:m];
	BOOL alreadyNamed = m.serviceNamesAuthor;
	if (!body.length)
		return who.length && !alreadyNamed ? who : nil;
	return (who.length && !alreadyNamed)
		? [NSString stringWithFormat:@"%@ %@", who, body]
		: body;
}

- (NSDictionary *)fileStateFor:(TGMessagePresentation *)m {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *docId = media.fileId;
	long long size = media.fileSize;
	long long got = media.downloadedSize;
	BOOL local = media.isDownloaded;
	BOOL active = media.isDownloading;
	NSString *path = media.localPath;

	TGFileState *live = docId ? [TGFileDownloadService knownStateOfFile:[docId longLongValue]]
							   : nil;
	if (live) {
		if (live.size > 0)
			size = live.size;
		got = live.downloaded;
		local = live.complete;
		active = live.active;
		if (live.path.length)
			path = live.path;
	}
	if (docId && [self.filesBeingFetched containsObject:docId])
		active = active || !local;

	CGFloat progress = (size > 0 && got > 0) ? MIN(1.0f, (CGFloat)got / (CGFloat)size) : 0.0f;
	return @{@"size" : @(size), @"downloaded" : @(got), @"local" : @(local), @"active" : @(active), @"path" : path, @"progress" : @(progress)};
}

- (TGFileStatusKind)statusKindForFileState:(NSDictionary *)state
								  playable:(BOOL)playable
								   playing:(BOOL)playing {
	return TGFileStatusKindForState(state, playable, playing);
}

- (NSString *)fileSubtitleFor:(TGMessagePresentation *)m state:(NSDictionary *)state {
	TDMessageContentKind kind = m.kind;
	long long size = [state[@"size"] longLongValue];
	if ([state[@"active"] boolValue] && ![state[@"local"] boolValue] && size > 0)
		return [NSString stringWithFormat:@"%@ / %@",
			TGFormatByteCount([state[@"downloaded"] longLongValue]),
			TGFormatByteCount(size)];

	if (kind == TDMessageContentKindMessageAudio) {
		TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
		NSString *performer = media.performer;
		NSInteger seconds = media.duration;
		NSString *length = seconds > 0 ? TGDurationText(seconds) : nil;
		if (performer.length && length.length)
			return [NSString stringWithFormat:@"%@ • %@", performer, length];
		if (performer.length)
			return performer;
		return length.length ? length : TGFormatByteCount(size);
	}

	return TGFormatByteCount(size);
}

- (NSString *)fileTitleFor:(TGMessagePresentation *)m {
	TDMessageContentKind kind = m.kind;
	if (kind == TDMessageContentKindMessageAudio) {
		NSString *title = [TGMessageMedia mediaOf:m.message].title;
		if (title.length)
			return title;
	}
	NSString *name = [TGMessageMedia mediaOf:m.message].fileName;
	if (name.length)
		return name;
	return kind == TDMessageContentKindMessageAudio
		? TGStr_SharedMedia_CategoryOther()
		: TGStr_Message_File();
}

- (NSString *)contactNameFor:(TGMessagePresentation *)m {
	NSString *first = ((TDMessageContact *)m.message.content).contact.firstName;
	NSString *last = ((TDMessageContact *)m.message.content).contact.lastName;
	NSMutableArray<NSString *> *parts = [NSMutableArray array];
	if (first.length)
		[parts addObject:first];
	if (last.length)
		[parts addObject:last];
	NSString *name = [parts componentsJoinedByString:@" "];
	if (name.length)
		return name;
	NSArray *lines = [[self textOf:m] componentsSeparatedByString:@"\n"];
	return lines.count ? lines[0] : nil;
}

- (NSString *)contactPhoneFor:(TGMessagePresentation *)m {
	NSString *phone = ((TDMessageContact *)m.message.content).contact.phoneNumber;
	if (phone.length)
		return [phone hasPrefix:@"+"] ? phone
									  : [@"+" stringByAppendingString:phone];
	NSArray *lines = [[self textOf:m] componentsSeparatedByString:@"\n"];
	return lines.count > 1 ? lines[1] : nil;
}

- (BOOL)fileCellShowsThumbnailFor:(TGMessagePresentation *)m {
	if (m.kind != TDMessageContentKindMessageDocument)
		return NO;
	if ([TGMessageMedia mediaOf:m.message].thumbnailFileId)
		return YES;
	return m.minithumbnail != nil;
}

- (NSString *)fileCaptionFor:(TGMessagePresentation *)m {
	if (m.message.content.kind == TDMessageContentKindMessageContact)
		return nil;
	if (!m.caption.length)
		return nil;
	NSString *text = [self textOf:m];
	return text.length ? text : nil;
}

- (CGFloat)fileCellTileSideFor:(TGMessagePresentation *)m {
	if (m.message.content.kind == TDMessageContentKindMessageContact)
		return 44.0f;
	return [self fileCellShowsThumbnailFor:m] ? 60.0f : 44.0f;
}

- (NSString *)clockTextForSeconds:(NSInteger)seconds {
	return TGClockText(seconds);
}

- (TGAudioMetadata *)audioTagsFor:(TGMessagePresentation *)m {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	int64_t fileId = media.fileId.longLongValue;
	if (!fileId)
		return nil;
	TGAudioMetadata *cached = [TGAudioMetadata cachedForUniqueId:media.uniqueId];
	if (cached)
		return cached;
	if (([m.message.content isKindOfClass:TDMessageAudio.class] && ((TDMessageAudio *)m.message.content).audio.audio.local.isDownloadingCompleted) ||
		[[TGMusicPlayer shared] isCurrentMessage:m.message.identifier inChat:self.chatId])
		[TGAudioMetadata requestForFileId:fileId uniqueId:media.uniqueId];
	return nil;
}

- (NSString *)audioTitleFor:(TGMessagePresentation *)m tags:(TGAudioMetadata *)tags {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSString *name = media.fileName;
	NSString *bare = name.length
		? [name.lastPathComponent stringByDeletingPathExtension]
		: nil;

	NSString *tagged = media.title.length ? media.title : tags.title;
	if (tagged.length) {
		if (name.length && ([tagged isEqualToString:name] || [tagged isEqualToString:name.lastPathComponent]))
			return bare.length ? bare : tagged;
		return tagged;
	}
	return bare.length ? bare : TGStr_MediaPlayer_UnknownTrack();
}

- (NSString *)audioPerformerFor:(TGMessagePresentation *)m tags:(TGAudioMetadata *)tags {
	NSString *performer = [TGMessageMedia mediaOf:m.message].performer;
	if (performer.length)
		return performer;
	if (tags.performer.length)
		return tags.performer;
	return TGStr_MediaPlayer_UnknownArtist();
}

- (NSString *)audioArtistFor:(TGMessagePresentation *)m
						tags:(TGAudioMetadata *)tags
					   state:(NSDictionary *)state {
	long long size = [state[@"size"] longLongValue];
	if ([state[@"active"] boolValue] && ![state[@"local"] boolValue] && size > 0)
		return [NSString stringWithFormat:@"%@ / %@",
			TGFormatByteCount([state[@"downloaded"] longLongValue]),
			TGFormatByteCount(size)];
	return [self audioPerformerFor:m tags:tags];
}

- (NSString *)audioLiveClockTextWithDuration:(NSInteger)fallback {
	TGMusicPlayer *player = [TGMusicPlayer shared];
	NSInteger total = (player.duration > 0.5) ? (NSInteger)player.duration : fallback;
	return [NSString stringWithFormat:@"%@ / %@",
		[self clockTextForSeconds:(NSInteger)player.currentTime],
		[self clockTextForSeconds:total]];
}

- (NSString *)audioClockTextFor:(TGMessagePresentation *)m current:(BOOL)current {
	NSInteger total = [TGMessageMedia mediaOf:m.message].duration;
	if (!current)
		return [self clockTextForSeconds:total];
	return [self audioLiveClockTextWithDuration:total];
}

- (NSString *)audioClockTemplateFor:(TGMessagePresentation *)m {
	NSString *total = [self clockTextForSeconds:[TGMessageMedia mediaOf:m.message].duration];
	NSMutableString *elapsed = [NSMutableString stringWithCapacity:total.length];
	for (NSInteger i = 0; i < total.length; i++) {
		unichar c = [total characterAtIndex:i];
		[elapsed appendFormat:@"%C", (unichar)((c == ':') ? c : '0')];
	}
	return [NSString stringWithFormat:@"%@ / %@", elapsed, total];
}

- (TGRichTextLayout *)quoteLayoutFor:(TGMessagePresentation *)m
								text:(NSString *)text
							   width:(CGFloat)width {
	NSArray *entities = [self quoteEntitiesFor:m];
	if (!entities.count || !text.length || width < 10)
		return nil;

	BOOL isFragment = m.replyIsFragment;
	NSInteger shift = isFragment ? 1 : 0;
	NSInteger surroundingQuoteMarks = isFragment ? 2 : 0;
	NSString *fragment = m.replyText;
	if (text.length != fragment.length + (NSUInteger)surroundingQuoteMarks)
		return nil;
	NSArray<TDTextEntity *> *shifted = TGShiftedTypedEntities(entities, shift);

	TGTheme *theme = [TGTheme shared];
	UIColor *accent = TGActiveChatThemeAccentColour(self.chatId) ?: [theme accentColour];
	TGRichTextPalette *palette =
		[TGRichTextPalette paletteWithFont:[UIFont systemFontOfSize:13]
									colour:[theme primaryTextColour]
								linkColour:TGMessageLinkColour()
							  accentColour:accent];
	palette.underlineLinks = NO;
	NSAttributedString *styled = TGRichTextBuild(text, shifted, palette, YES);
	NSTextAlignment alignment = TGTextIsRightToLeft(text) ? NSTextAlignmentRight : NSTextAlignmentLeft;
	return [TGRichTextLayout layoutWithText:styled width:width maxLines:1
								  alignment:alignment
							 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]
									 glyphs:TGEmojiSystemGlyphs()];
}

- (TGBubbleCellKind)bubbleCellKindAtIndexPath:(NSIndexPath *)indexPath {
	TGMessagePresentation *m = [self messageAtRow:indexPath.row];
	if (!m)
		return TGBubbleCellKindEmpty;
	BOOL isAlbum = [self albumAtRow:indexPath.row] != nil &&
		[self mosaicForRow:indexPath.row] != nil;
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSString *animatedStickerPath = media.isAnimatedSticker ? self.lottiePaths[media.fileId] : nil;
	return TGBubbleCellKindForMessage(m.kind, isAlbum, m.isService,
		animatedStickerPath != nil, [self messageIsSticker:m], [self messageBurnsOnOpening:m]);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	TGBubbleCellKind kind = [self bubbleCellKindAtIndexPath:indexPath];
	if (kind == TGBubbleCellKindEmpty) {
		NSString *reuse = TGBubbleReuseIdentifierForCellKind(kind);
		UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
		if (!cell)
			cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
										  reuseIdentifier:reuse];
		return cell;
	}
	[self tg_refreshLayoutContextIfNeeded];
	return [self.layoutBridge cellForRow:indexPath.row inTable:tableView];
}

- (long)dayOrdinalForMessage:(TGMessagePresentation *)m {
	time_t stamp = (time_t)m.message.date;
	struct tm parts;
	localtime_r(&stamp, &parts);
	return (long)parts.tm_year * 512 + parts.tm_yday;
}

- (NSString *)dayStringForMessage:(TGMessagePresentation *)m {
	return [TGDateUtils stringForDayDivider:(int)m.message.date];
}

- (BOOL)rowOpensNewDay:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	if (!m || !m.message.date)
		return NO;
	if (row == 0)
		return YES;
	TGMessagePresentation *prev = [self messageAtRow:row - 1];
	if (!prev.message.date)
		return NO;
	return [self dayOrdinalForMessage:prev] != [self dayOrdinalForMessage:m];
}

- (NSInteger)firstRowPastTheReadMark {
	NSInteger count = [self displayRowCount];
	for (NSInteger i = 0; i < count; i++) {
		TGMessagePresentation *m = [self messageAtRow:i];
		if (![m.messageId isKindOfClass:NSNumber.class])
			continue;
		if (TGChatMessageCountsAsUnread(m.message.isOutgoing || m.isService, m.message.identifier,
				self.lastReadInboxOnOpen, NO))
			return i;
	}
	return NSNotFound;
}

- (NSInteger)unreadCountLoadedAtOpen {
	NSInteger unread = 0;
	for (TGMessagePresentation *m in self.messages) {
		if (![m.messageId isKindOfClass:NSNumber.class])
			continue;
		if (TGChatMessageCountsAsUnread(m.message.isOutgoing || m.isService, m.message.identifier,
				self.lastReadInboxOnOpen, NO))
			unread++;
	}
	return unread;
}

- (NSInteger)unreadDividerRow {
	if (self.chatSearchBar || self.unreadOnOpen <= 0)
		return NSNotFound;
	if (self.messages && self.cachedUnreadKey == self.messages)
		return self.cachedUnreadRow;
	NSInteger row = NSNotFound;
	if (TGChatUnreadStartIsLoaded(self.lastReadInboxOnOpen, self.unreadOnOpen, [self unreadCountLoadedAtOpen]))
		row = [self firstRowPastTheReadMark];
	self.cachedUnreadKey = self.messages;
	self.cachedUnreadRow = row;
	return row;
}

@end
