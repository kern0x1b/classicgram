#import "TGClient+ChatState.h"
#import "TGDecodeFault.h"
#import "TDObject+Decode.h"
#import "TGSharedMediaVisibility.h"
#import "TGDateUtils.h"
#import "TGMediaViewControllerInternal.h"
#import "TGClient+Files.h"
#import "TGClient+Notifications.h"
#import "TGFlattenFiles.h"
#import "TGMessageModel.h"
#import "TGMessagesDerivation.h"
#import "TGByteFormat.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGImageRender.h"
#import "TGChatService.h"
#import "TGContactsService.h"

const CGFloat kMediaRowHeight = 79.0f;
const CGFloat kMediaBannerHeight = 45.0f;
const NSInteger kMediaPageSize = 50;
const CGFloat kMediaPageGap = 40.0f;
const CGFloat kMediaScopeHeight = 44.0f;
const CGFloat kMediaScopeButtonHeight = 30.0f;
const CGFloat kMediaTopBarFallbackHeight = 44.0f;

CGFloat TGMediaTopBarHeight(void) {
	UIImage *panel = [UIImage imageNamed:@"GalleryTopPanel.png"];
	return panel ? panel.size.height : kMediaTopBarFallbackHeight;
}

CGFloat TGMediaStatusBarInset(void) {
	CGRect frame = [UIApplication sharedApplication].statusBarFrame;
	CGFloat inset = MIN(frame.size.width, frame.size.height);
	if (inset < 1.0f)
		inset = 20.0f;
	return inset;
}

UIImage *TGMediaPauseGlyph(CGSize size) {
	if (size.width < 8 || size.height < 8)
		size = CGSizeMake(44, 44);

	UIImage *image = TGRenderImage(size, NO, 0.0f, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGContextSetRGBFillColor(ctx, 0.0f, 0.0f, 0.0f, 0.35f);
		CGContextFillEllipseInRect(ctx, CGRectMake(0, 0, size.width, size.height));

		CGFloat barWidth = size.width * 0.12f;
		CGFloat barHeight = size.height * 0.36f;
		CGFloat gap = size.width * 0.10f;
		CGFloat top = (size.height - barHeight) / 2.0f;
		CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 0.92f);
		CGContextFillRect(ctx, CGRectMake(size.width / 2.0f - gap / 2.0f - barWidth, top, barWidth, barHeight));
		CGContextFillRect(ctx, CGRectMake(size.width / 2.0f + gap / 2.0f, top, barWidth, barHeight));
	});
	return image;
}

CGFloat TGMediaFullScreenWidth(void) {
	CGSize screen = [UIScreen mainScreen].bounds.size;
	return MAX(screen.width, screen.height);
}

TDPhoto *TGMediaPhotoForItem(NSDictionary *item) {
	TDMessage *message = item[@"message"];
	return [message.content isKindOfClass:TDMessagePhoto.class] ? ((TDMessagePhoto *)message.content).photo : nil;
}

TDMinithumbnail *TGMediaMinithumbForItem(NSDictionary *item) {
	TDMessageContent *content = ((TDMessage *)item[@"message"]).content;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).photo.minithumbnail;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).video.minithumbnail;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).animation.minithumbnail;
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}
}

NSNumber *TGMediaPhotoFileIdForItem(NSDictionary *item, CGFloat width, CGFloat scale) {
	TDPhotoSize *chosen = TGBestPhotoSizeForWidthScale(TGMediaPhotoForItem(item).sizes, width, scale);
	return chosen ? @(chosen.photo.identifier) : nil;
}

NSMutableDictionary *TGMediaPhotoFields(TDPhoto *photo, CGFloat scale) {
	if (photo.sizes.count == 0)
		return nil;
	TDPhotoSize *small = TGBestPhotoSizeForWidthScale(photo.sizes, kMediaTileSide, scale);
	TDPhotoSize *large = TGBestPhotoSizeForWidthScale(photo.sizes, TGMediaFullScreenWidth(), scale);

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	fields[@"thumbId"] = @(small.photo.identifier);
	NSString *thumbUnique = small.photo.remote.uniqueId;
	if (thumbUnique.length)
		fields[@"thumbUniqueId"] = thumbUnique;
	fields[@"fullId"] = @(large.photo.identifier);
	fields[@"fileType"] = TGFileTypePhoto;
	return fields;
}

NSMutableDictionary *TGMediaMovingImageFields(TDThumbnail *thumbnail, TDFile *file,
	int32_t duration, NSString *fileType) {
	TDFile *thumbFile = TGDecodableThumbnailFile(thumbnail);

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	if (thumbFile)
		fields[@"thumbId"] = @(thumbFile.identifier);
	NSString *thumbUnique = thumbFile.remote.uniqueId;
	if (thumbUnique.length)
		fields[@"thumbUniqueId"] = thumbUnique;
	if (file)
		fields[@"fullId"] = @(file.identifier);
	fields[@"duration"] = @(duration);
	fields[@"fileType"] = fileType;
	fields[@"isVideo"] = @(YES);
	return fields;
}

static NSString *TGMediaSenderName(TDMessage *message) {
	int64_t userId = TGMessageSenderUserId(message);
	if (userId)
		return [TGContactsService nameForUserId:userId];
	int64_t chatId = TGMessageSenderChatId(message);
	return chatId ? ([TGChatService titleForChatId:chatId]) : nil;
}

static TDMessage *TGMediaTypedMessage(id message) {
	if ([message isKindOfClass:TDMessage.class])
		return message;
	if (![message isKindOfClass:NSDictionary.class])
		return nil;
	id typed = ((NSDictionary *)message)[TGMessageModelKey];
	if ([typed isKindOfClass:NSDictionary.class])
		return [TDMessage decodeJSON:typed source:TGDecodeSourceAnswer];
	return [typed isKindOfClass:TDMessage.class] ? typed
		: [TDMessage decodeJSON:message source:TGDecodeSourceAnswer];
}

NSDictionary *TGMediaItemFromMessage(NSDictionary *message) {
	TDMessage *typed = TGMediaTypedMessage(message);
	if (!typed || !TGSharedMediaShowsMessage(typed))
		return nil;

	TDMessageContent *content = typed.content;
	CGFloat scale = [UIScreen mainScreen].scale;

	NSMutableDictionary *fields = nil;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			fields = TGMediaPhotoFields(((TDMessagePhoto *)content).photo, scale);
			break;
		case TDMessageContentKindMessageVideo: {
			TDVideo *video = ((TDMessageVideo *)content).video;
			fields = TGMediaMovingImageFields(video.thumbnail, video.video, video.duration,
				TGFileTypeVideo);
			break;
		}
		case TDMessageContentKindMessageAnimation: {
			TDAnimation *animation = ((TDMessageAnimation *)content).animation;
			fields = TGMediaMovingImageFields(animation.thumbnail, animation.animation,
				animation.duration, TGFileTypeAnimation);
			break;
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}

	if (!fields)
		return nil;

	NSNumber *thumbId = fields[@"thumbId"];
	NSNumber *fullId = fields[@"fullId"];
	NSInteger duration = [fields[@"duration"] integerValue];
	BOOL isVideo = [fields[@"isVideo"] boolValue];
	NSString *fileType = fields[@"fileType"];
	NSString *thumbUniqueId = fields[@"thumbUniqueId"];

	if (![thumbId isKindOfClass:NSNumber.class] && ![fullId isKindOfClass:NSNumber.class])
		return nil;

	NSString *caption = TGMessageContentCaption(content).text;
	NSString *author = typed.isOutgoing ? @"" : TGMediaSenderName(typed);

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"message" : typed,
		@"thumbId" : [thumbId isKindOfClass:NSNumber.class] ? thumbId : (fullId ?: @(0)),
		@"fullId" : [fullId isKindOfClass:NSNumber.class] ? fullId : (thumbId ?: @(0)),
		@"duration" : @(duration),
		@"isVideo" : @(isVideo),
		@"fileType" : fileType,
	}];
	if (caption)
		item[@"caption"] = caption;
	if (author)
		item[@"author"] = author;
	if ([thumbUniqueId isKindOfClass:NSString.class] && thumbUniqueId.length)
		item[@"thumbUniqueId"] = thumbUniqueId;
	return item;
}

NSArray *TGMediaScopeTitles(void) {
	static NSArray *titles = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		titles = @[ TGStr_PeerInfo_PaneMedia(), TGStr_PeerInfo_PaneFiles(),
			TGStr_PeerInfo_PaneLinks(), TGStr_Cache_Music(),
			TGStr_PeerInfo_PaneGifs(), TGStr_PeerInfo_PaneVoiceAndVideo() ];
	});
	return titles;
}

TDSearchMessagesFilter *TGMediaFilterForScope(NSInteger scope) {
	switch (scope) {
		case TGMediaScopeFiles:
			return [[TDSearchMessagesFilterDocument alloc] init];
		case TGMediaScopeLinks:
			return [[TDSearchMessagesFilterUrl alloc] init];
		case TGMediaScopeMusic:
			return [[TDSearchMessagesFilterAudio alloc] init];
		case TGMediaScopeGifs:
			return [[TDSearchMessagesFilterAnimation alloc] init];
		case TGMediaScopeVoice:
			return [[TDSearchMessagesFilterVoiceAndVideoNote alloc] init];
		case TGMediaScopeMedia:
			return [[TDSearchMessagesFilterPhotoAndVideo alloc] init];
	}
	return @"searchMessagesFilterPhotoAndVideo";
}

BOOL TGMediaScopeIsGrid(NSInteger scope) {
	return scope == TGMediaScopeMedia || scope == TGMediaScopeGifs;
}

NSString *TGMediaEmptyTextForScope(NSInteger scope) {
	switch (scope) {
		case TGMediaScopeFiles:
			return TGStr_Media_NoSharedFiles();
		case TGMediaScopeLinks:
			return TGStr_Media_NoSharedLinks();
		case TGMediaScopeMusic:
			return TGStr_Media_NoSharedMusic();
		case TGMediaScopeGifs:
			return TGStr_Media_NoSharedGifs();
		case TGMediaScopeVoice:
			return TGStr_Media_NoSharedVoiceMessages();
		case TGMediaScopeMedia:
			return TGStr_Media_NoPhotosInThisConversation();
	}
	return TGStr_Media_NoPhotosInThisConversation();
}

NSString *TGMediaMonthForDate(NSInteger date) {
	if (date <= 0)
		return @"";
	return [TGDateUtils stringForMonthAndYear:(int)date];
}

NSString *TGMediaDayForDate(NSInteger date) {
	if (date <= 0)
		return @"";
	return [TGDateUtils stringForDateAndTime:(int)date];
}

NSString *TGMediaFirstUrlInText(NSString *text, TDLinkPreview *page) {
	if (page.url.length)
		return page.url;

	if (text.length == 0)
		return nil;

	static NSDataDetector *detector = nil;
	if (!detector) {
		detector = [NSDataDetector dataDetectorWithTypes:NSTextCheckingTypeLink error:NULL];
	}
	NSRange fullRange = NSMakeRange(0, text.length);
	NSTextCheckingResult *match = [detector firstMatchInString:text options:0 range:fullRange];
	if (match && match.URL)
		return [match.URL absoluteString];
	return nil;
}

NSMutableDictionary *TGMediaDocumentFields(TDDocument *document) {
	TDFile *file = document.document;
	long long size = file.size > 0 ? file.size : file.expectedSize;

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	fields[@"title"] = document.fileName.length ? document.fileName : TGStr_Message_File();
	if (file)
		fields[@"fileId"] = @(file.identifier);
	fields[@"size"] = @(size);
	fields[@"detail"] = TGMediaFormatBytes(size);
	if (document.mimeType)
		fields[@"mime"] = document.mimeType;
	return fields;
}

NSMutableDictionary *TGMediaAudioFields(TDAudio *audio) {
	NSString *name = audio.title.length ? audio.title : audio.fileName;
	TDFile *file = audio.audio;
	long long size = file.size > 0 ? file.size : file.expectedSize;

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	fields[@"title"] = name.length ? name : TGStr_MediaPlayer_UnknownTrack();
	if (file)
		fields[@"fileId"] = @(file.identifier);
	fields[@"fileType"] = TGFileTypeAudio;
	if (audio.mimeType)
		fields[@"mime"] = audio.mimeType;
	fields[@"size"] = @(size);
	fields[@"duration"] = @(audio.duration);
	fields[@"detail"] = audio.performer.length
		? [NSString stringWithFormat:@"%@ · %@", audio.performer, TGMediaFormatDuration(audio.duration)]
		: TGMediaFormatDuration(audio.duration);
	return fields;
}

NSMutableDictionary *TGMediaLinkFields(TDMessageContent *content) {
	NSString *body = TGMessageContentText(content).text ?: TGMessageContentCaption(content).text;
	TDLinkPreview *page = [content isKindOfClass:TDMessageText.class] ? ((TDMessageText *)content).linkPreview : nil;
	NSString *found = TGMediaFirstUrlInText(body, page);
	if (!found.length)
		return nil;

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	fields[@"url"] = found;
	fields[@"title"] = page.title.length ? page.title : found;
	fields[@"detail"] = found;
	return fields;
}

NSMutableDictionary *TGMediaVoiceFields(TDMessageContent *content) {
	BOOL isVideoNote = content.kind == TDMessageContentKindMessageVideoNote;
	TDFile *file = nil;
	int32_t duration = 0;
	if (isVideoNote) {
		TDVideoNote *note = ((TDMessageVideoNote *)content).videoNote;
		file = note.video;
		duration = note.duration;
	} else {
		TDVoiceNote *note = ((TDMessageVoiceNote *)content).voiceNote;
		file = note.voice;
		duration = note.duration;
	}
	if (!file)
		return nil;

	NSMutableDictionary *fields = [NSMutableDictionary dictionary];
	fields[@"title"] = isVideoNote ? TGStr_Message_VideoMessage() : TGStr_Message_Audio();
	fields[@"fileId"] = @(file.identifier);
	fields[@"fileType"] = TGFileTypeDocument;
	fields[@"duration"] = @(duration);
	fields[@"detail"] = TGMediaFormatDuration(duration);
	fields[@"isVideoNote"] = @(isVideoNote);
	return fields;
}

NSDictionary *TGMediaListItemFromMessage(NSDictionary *message, NSInteger scope) {
	TDMessage *typed = TGMediaTypedMessage(message);
	if (!typed || !TGSharedMediaShowsMessage(typed))
		return nil;

	TDMessageContent *content = typed.content;
	NSMutableDictionary *fields = nil;
	if (scope == TGMediaScopeFiles) {
		if (content.kind != TDMessageContentKindMessageDocument)
			return nil;
		fields = TGMediaDocumentFields(((TDMessageDocument *)content).document);
	} else if (scope == TGMediaScopeMusic) {
		if (content.kind != TDMessageContentKindMessageAudio)
			return nil;
		fields = TGMediaAudioFields(((TDMessageAudio *)content).audio);
	} else if (scope == TGMediaScopeVoice) {
		if (content.kind != TDMessageContentKindMessageVoiceNote &&
			content.kind != TDMessageContentKindMessageVideoNote)
			return nil;
		fields = TGMediaVoiceFields(content);
	} else {
		fields = TGMediaLinkFields(content);
	}

	if (!fields)
		return nil;

	NSNumber *fileId = fields[@"fileId"];
	if (scope != TGMediaScopeLinks && ![fileId isKindOfClass:NSNumber.class])
		return nil;

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"message" : typed,
		@"chatId" : @(typed.chatId),
		@"title" : fields[@"title"] ?: @"",
		@"detail" : fields[@"detail"] ?: @"",
		@"url" : fields[@"url"] ?: @"",
		@"fileId" : [fileId isKindOfClass:NSNumber.class] ? fileId : @(0),
		@"size" : fields[@"size"] ?: @(0),
		@"duration" : fields[@"duration"] ?: @(0),
		@"mime" : fields[@"mime"] ?: @"",
		@"fileType" : fields[@"fileType"] ?: TGFileTypeDocument,
		@"outgoing" : @(typed.isOutgoing),
		@"senderId" : @(TGMessageSenderUserId(typed)),
		@"list" : @(YES),
	}];
	NSString *senderName = TGMediaSenderName(typed);
	if (senderName)
		item[@"senderName"] = senderName;
	if (scope == TGMediaScopeVoice)
		item[@"isVideoNote"] = fields[@"isVideoNote"] ?: @(NO);
	return item;
}
