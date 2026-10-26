#import "TGFlattenMessageContent.h"
#import "TGBase64.h"
#import "TDMessageContent.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFMCDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSArray *TGFMCArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSString *TGFMCString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSNumber *TGFMCNumber(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : @0;
}

static NSNumber *TGFMCFileId(id file) {
	NSDictionary *dict = TGFMCDict(file);
	return dict ? TGFMCNumber(TGFlattenDictOf(dict)[@"id"]) : @0;
}

static NSNumber *TGFMCThumbId(id owner) {
	NSDictionary *dict = TGFMCDict(owner);
	NSDictionary *thumbnail = TGFMCDict(TGFlattenDictOf(dict)[@"thumbnail"]);
	return TGFMCFileId(TGFlattenDictOf(thumbnail)[@"file"]);
}

const NSInteger kSelfDestructViewOnce = -1;

NSDictionary *TGMCSelfDestruct(NSInteger seconds) {
	if (seconds == kSelfDestructViewOnce)
		return @{@"@type" : @"messageSelfDestructTypeImmediately"};
	if (seconds <= 0)
		return nil;
	return @{@"@type" : @"messageSelfDestructTypeTimer",
		@"self_destruct_time" : @(seconds)};
}

NSString *TGMCEntityKind(NSString *typeName) {
	if ([typeName hasPrefix:@"textEntityType"])
		return [typeName substringFromIndex:14];
	return typeName ?: @"";
}

NSArray *TGMCFlattenEntities(id rawEntities) {
	NSArray *entities = TGFMCArray(rawEntities);
	NSMutableArray *out = [NSMutableArray array];
	for (id item in TGFlattenCollectionOf(entities)) {
		NSDictionary *entity = TGFMCDict(item);
		NSDictionary *type = TGFMCDict(TGFlattenDictOf(entity)[@"type"]);
		if (!entity || !type)
			continue;
		[out addObject:@{
			@"offset" : TGFMCNumber(TGFlattenDictOf(entity)[@"offset"]),
			@"length" : TGFMCNumber(TGFlattenDictOf(entity)[@"length"]),
			@"kind" : TGMCEntityKind(TGFMCString(TGFlattenDictOf(type)[@"@type"])),
			@"url" : TGFMCString(TGFlattenDictOf(type)[@"url"]),
			@"userId" : TGFMCNumber(TGFlattenDictOf(type)[@"user_id"]),
			@"language" : TGFMCString(TGFlattenDictOf(type)[@"language"]),
			@"timestamp" : TGFMCNumber(TGFlattenDictOf(type)[@"media_timestamp"]),
			@"unixTime" : TGFMCNumber(TGFlattenDictOf(type)[@"unix_time"]),
			@"customEmojiId" : @(TGFlattenLongLong(TGFlattenDictOf(type)[@"custom_emoji_id"])),
		}];
	}
	return out;
}

NSData *TGMCBase64(id value) {
	return TGBase64Decode(value);
}

NSDictionary *TGMCMediaInfo(NSDictionary *message) {
	NSDictionary *content = TGFMCDict(TGFlattenDictOf(message)[@"content"]);
	NSString *kind = TGFMCString(TGFlattenDictOf(content)[@"@type"]);
	if (![TGFlattenCollectionOf(content) count])
		return nil;

	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	info[@"kind"] = kind;
	info[@"fileId"] = @0;
	info[@"thumbId"] = @0;
	info[@"fileName"] = @"";
	info[@"mimeType"] = @"";
	info[@"size"] = @0;
	info[@"width"] = @0;
	info[@"height"] = @0;
	info[@"duration"] = @0;
	info[@"title"] = @"";
	info[@"performer"] = @"";
	info[@"waveform"] = [NSData data];
	info[@"minithumb"] = [NSData data];
	info[@"hasSpoiler"] = @(TGFlattenBool(TGFlattenDictOf(content)[@"has_spoiler"]));
	info[@"isSecret"] = @(TGFlattenBool(TGFlattenDictOf(content)[@"is_secret"]));
	info[@"isViewed"] = @(TGFlattenBool(TGFlattenDictOf(content)[@"is_viewed"]) ||
		TGFlattenBool(TGFlattenDictOf(content)[@"is_listened"]));
	info[@"caption"] = TGFMCString(TGFlattenDictOf(TGFMCDict(TGFlattenDictOf(content)[@"caption"]))[@"text"]);

	NSDictionary *media = nil;
	NSDictionary *mainFile = nil;

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto: {
			NSArray *sizes = TGFMCArray(TGFlattenDictOf(TGFMCDict(TGFlattenDictOf(content)[@"photo"]))[@"sizes"]);
			NSDictionary *largest = TGFMCDict([sizes lastObject]);
			mainFile = TGFMCDict(TGFlattenDictOf(largest)[@"photo"]);
			info[@"width"] = TGFMCNumber(TGFlattenDictOf(largest)[@"width"]);
			info[@"height"] = TGFMCNumber(TGFlattenDictOf(largest)[@"height"]);
			NSDictionary *smallest = TGFMCDict([sizes firstObject]);
			info[@"thumbId"] = TGFMCFileId(TGFlattenDictOf(smallest)[@"photo"]);
			media = TGFMCDict(TGFlattenDictOf(content)[@"photo"]);
			break;
		}
		case TDMessageContentKindMessageVideo: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"video"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"video"]);
			break;
		}
		case TDMessageContentKindMessageAnimation: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"animation"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"animation"]);
			break;
		}
		case TDMessageContentKindMessageDocument: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"document"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"document"]);
			break;
		}
		case TDMessageContentKindMessageAudio: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"audio"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"audio"]);
			info[@"title"] = TGFMCString(TGFlattenDictOf(media)[@"title"]);
			info[@"performer"] = TGFMCString(TGFlattenDictOf(media)[@"performer"]);
			NSDictionary *cover = TGFMCDict(TGFlattenDictOf(media)[@"album_cover_thumbnail"]);
			info[@"thumbId"] = TGFMCFileId(TGFlattenDictOf(cover)[@"file"]);
			break;
		}
		case TDMessageContentKindMessageVoiceNote: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"voice_note"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"voice"]);
			info[@"waveform"] = TGMCBase64(TGFlattenDictOf(media)[@"waveform"]);
			break;
		}
		case TDMessageContentKindMessageVideoNote: {
			media = TGFMCDict(TGFlattenDictOf(content)[@"video_note"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"video"]);
			info[@"width"] = TGFMCNumber(TGFlattenDictOf(media)[@"length"]);
			info[@"height"] = TGFMCNumber(TGFlattenDictOf(media)[@"length"]);
			break;
		}
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji: {
			BOOL isAnimatedEmoji = contentKind == TDMessageContentKindMessageAnimatedEmoji;
			media = isAnimatedEmoji
				? TGFMCDict(TGFlattenDictOf(TGFMCDict(TGFlattenDictOf(content)[@"animated_emoji"]))[@"sticker"])
				: TGFMCDict(TGFlattenDictOf(content)[@"sticker"]);
			mainFile = TGFMCDict(TGFlattenDictOf(media)[@"sticker"]);
			info[@"title"] = isAnimatedEmoji
				? TGFMCString(TGFlattenDictOf(content)[@"emoji"])
				: TGFMCString(TGFlattenDictOf(media)[@"emoji"]);
			break;
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatAddedToCommunity:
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
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}

	if (media) {
		if (TGFlattenInteger(TGFMCNumber(TGFlattenDictOf(info)[@"width"])) == 0)
			info[@"width"] = TGFMCNumber(TGFlattenDictOf(media)[@"width"]);
		if (TGFlattenInteger(TGFMCNumber(TGFlattenDictOf(info)[@"height"])) == 0)
			info[@"height"] = TGFMCNumber(TGFlattenDictOf(media)[@"height"]);
		info[@"duration"] = TGFMCNumber(TGFlattenDictOf(media)[@"duration"]);
		info[@"fileName"] = TGFMCString(TGFlattenDictOf(media)[@"file_name"]);
		info[@"mimeType"] = TGFMCString(TGFlattenDictOf(media)[@"mime_type"]);
		if (TGFlattenLongLong(TGFMCNumber(TGFlattenDictOf(info)[@"thumbId"])) == 0)
			info[@"thumbId"] = TGFMCThumbId(media);
		NSDictionary *mini = TGFMCDict(TGFlattenDictOf(media)[@"minithumbnail"]);
		if (mini)
			info[@"minithumb"] = TGMCBase64(TGFlattenDictOf(mini)[@"data"]);
	}

	if (mainFile) {
		info[@"fileId"] = TGFMCNumber(TGFlattenDictOf(mainFile)[@"id"]);
		info[@"size"] = TGFMCNumber(TGFlattenDictOf(mainFile)[@"size"]);
	}

	return info;
}
