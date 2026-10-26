#import "TGFlattenFiles.h"
#import "TGBase64.h"
#import "TDMessageContent.h"
#import "TGFlattenValues.h"
#import "TDThumbnailFormat.h"

static NSArray *TGFilesArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGFilesDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGFilesString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSData *TGFilesDataFromBase64(id value) {
	return TGBase64Decode(value);
}

NSDictionary *TGFileInfo(NSDictionary *file) {
	if (![file isKindOfClass:NSDictionary.class] || !TGFlattenDictOf(file)[@"id"])
		return nil;
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	id expectedSize = TGFlattenDictOf(file)[@"expected_size"] ?: (TGFlattenDictOf(file)[@"size"] ?: @0);
	return @{
		@"id" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"size" : TGFlattenDictOf(file)[@"size"] ?: @0,
		@"expectedSize" : expectedSize,
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"downloadedSize" : TGFlattenDictOf(local)[@"downloaded_size"] ?: @0,
		@"prefixSize" : TGFlattenDictOf(local)[@"downloaded_prefix_size"] ?: @0,
		@"downloadOffset" : TGFlattenDictOf(local)[@"download_offset"] ?: @0,
		@"canBeDownloaded" : TGFlattenDictOf(local)[@"can_be_downloaded"] ?: @NO,
		@"canBeDeleted" : TGFlattenDictOf(local)[@"can_be_deleted"] ?: @NO,
		@"isDownloading" : TGFlattenDictOf(local)[@"is_downloading_active"] ?: @NO,
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
		@"isUploading" : TGFlattenDictOf(remote)[@"is_uploading_active"] ?: @NO,
		@"isUploaded" : TGFlattenDictOf(remote)[@"is_uploading_completed"] ?: @NO,
		@"uploadedSize" : TGFlattenDictOf(remote)[@"uploaded_size"] ?: @0,
		@"remoteId" : TGFilesString(TGFlattenDictOf(remote)[@"id"]),
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
	};
}

NSDictionary *TGFileOfMessageContent(NSDictionary *content, long long preferredFileId) {
	if (![content isKindOfClass:NSDictionary.class])
		return nil;
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);
	NSDictionary *file = nil;
	NSString *name = @"";
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessageDocument: {
			NSDictionary *doc = TGFilesDict(TGFlattenDictOf(content)[@"document"]);
			file = TGFilesDict(TGFlattenDictOf(doc)[@"document"]);
			name = TGFilesString(TGFlattenDictOf(doc)[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageVideo: {
			NSDictionary *video = TGFilesDict(TGFlattenDictOf(content)[@"video"]);
			file = TGFilesDict(TGFlattenDictOf(video)[@"video"]);
			name = TGFilesString(TGFlattenDictOf(video)[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageAudio: {
			NSDictionary *audio = TGFilesDict(TGFlattenDictOf(content)[@"audio"]);
			file = TGFilesDict(TGFlattenDictOf(audio)[@"audio"]);
			name = TGFilesString(TGFlattenDictOf(audio)[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageAnimation: {
			NSDictionary *animation = TGFilesDict(TGFlattenDictOf(content)[@"animation"]);
			file = TGFilesDict(TGFlattenDictOf(animation)[@"animation"]);
			name = TGFilesString(TGFlattenDictOf(animation)[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageVoiceNote: {
			file = TGFilesDict(TGFlattenDictOf(TGFilesDict(TGFlattenDictOf(content)[@"voice_note"]))[@"voice"]);
			break;
		}
		case TDMessageContentKindMessageVideoNote: {
			file = TGFilesDict(TGFlattenDictOf(TGFilesDict(TGFlattenDictOf(content)[@"video_note"]))[@"video"]);
			break;
		}
		case TDMessageContentKindMessagePhoto: {
			NSArray *sizes = TGFilesArray(TGFlattenDictOf(TGFilesDict(TGFlattenDictOf(content)[@"photo"]))[@"sizes"]);
			NSDictionary *photoFile = TGFilesDict(TGFlattenDictOf([sizes lastObject])[@"photo"]);
			NSDictionary *liveVideo = TGFilesDict(TGFlattenDictOf(content)[@"video"]);
			NSDictionary *liveVideoFile = TGFilesDict(TGFlattenDictOf(liveVideo)[@"video"]);
			if (preferredFileId && liveVideoFile &&
				TGFlattenLongLong(TGFlattenDictOf(liveVideoFile)[@"id"]) == preferredFileId) {
				file = liveVideoFile;
				name = TGFilesString(TGFlattenDictOf(liveVideo)[@"file_name"]);
			} else {
				file = photoFile;
			}
			break;
		}
		case TDMessageContentKindMessageSticker: {
			NSDictionary *sticker = TGFilesDict(TGFlattenDictOf(content)[@"sticker"]);
			file = TGFilesDict(TGFlattenDictOf(sticker)[@"sticker"]);
			name = TGFilesString(TGFlattenDictOf(sticker)[@"emoji"]);
			break;
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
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
			break;
	}
	if (!file)
		return nil;
	return @{@"file" : file, @"name" : name};
}

NSDictionary *TGBestPhotoSizeInSizesForWidthScale(NSArray *sizes, CGFloat width, CGFloat scale) {
	NSArray *list = TGFilesArray(sizes);
	if (![TGFlattenCollectionOf(list) count])
		return nil;
	if (scale <= 0)
		scale = 1;
	CGFloat wanted = width * scale;

	NSDictionary *best = nil;
	NSInteger bestWidth = 0;
	NSDictionary *largest = nil;
	NSInteger largestWidth = -1;

	for (NSDictionary *size in TGFlattenCollectionOf(list)) {
		if (![size isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *file = TGFilesDict(TGFlattenDictOf(size)[@"photo"]);
		if (!file)
			continue;
		NSInteger sizeWidth = TGFlattenInteger(TGFlattenDictOf(size)[@"width"]);
		if (sizeWidth > largestWidth) {
			largestWidth = sizeWidth;
			largest = size;
		}
		if (sizeWidth >= wanted && (!best || sizeWidth < bestWidth)) {
			best = size;
			bestWidth = sizeWidth;
		}
	}

	NSDictionary *chosen = best ?: largest;
	if (!chosen)
		return nil;
	NSDictionary *file = TGFilesDict(TGFlattenDictOf(chosen)[@"photo"]) ?: @{};
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	return @{
		@"fileId" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
		@"width" : TGFlattenDictOf(chosen)[@"width"] ?: @0,
		@"height" : TGFlattenDictOf(chosen)[@"height"] ?: @0,
		@"type" : TGFilesString(TGFlattenDictOf(chosen)[@"type"]),
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
	};
}

NSDictionary *TGDecodableThumbnail(NSDictionary *thumbnail) {
	NSDictionary *thumb = TGFilesDict(thumbnail);
	if (!thumb)
		return nil;
	NSString *format = TGFlattenStringOf(TGFlattenDictOf(TGFilesDict(TGFlattenDictOf(thumb)[@"format"]))[@"@type"]);
	if (TDThumbnailFormatKindForTypeName(format) != TDThumbnailFormatKindThumbnailFormatJpeg &&
		TDThumbnailFormatKindForTypeName(format) != TDThumbnailFormatKindThumbnailFormatPng)
		return nil;

	NSDictionary *file = TGFilesDict(TGFlattenDictOf(thumb)[@"file"]);
	if (!file)
		return nil;
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	return @{
		@"fileId" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
		@"width" : TGFlattenDictOf(thumb)[@"width"] ?: @0,
		@"height" : TGFlattenDictOf(thumb)[@"height"] ?: @0,
		@"type" : format ?: @"",
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
	};
}
