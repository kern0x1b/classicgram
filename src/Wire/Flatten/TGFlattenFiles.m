#import "TGFlattenFiles.h"
#import "TGBase64.h"
#import "TDMessageContent.h"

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
	if (![file isKindOfClass:NSDictionary.class] || !file[@"id"])
		return nil;
	NSDictionary *local = TGFilesDict(file[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(file[@"remote"]) ?: @{};
	id expectedSize = file[@"expected_size"] ?: (file[@"size"] ?: @0);
	return @{
		@"id" : file[@"id"] ?: @0,
		@"size" : file[@"size"] ?: @0,
		@"expectedSize" : expectedSize,
		@"path" : TGFilesString(local[@"path"]),
		@"downloadedSize" : local[@"downloaded_size"] ?: @0,
		@"prefixSize" : local[@"downloaded_prefix_size"] ?: @0,
		@"downloadOffset" : local[@"download_offset"] ?: @0,
		@"canBeDownloaded" : local[@"can_be_downloaded"] ?: @NO,
		@"canBeDeleted" : local[@"can_be_deleted"] ?: @NO,
		@"isDownloading" : local[@"is_downloading_active"] ?: @NO,
		@"isDownloaded" : local[@"is_downloading_completed"] ?: @NO,
		@"isUploading" : remote[@"is_uploading_active"] ?: @NO,
		@"isUploaded" : remote[@"is_uploading_completed"] ?: @NO,
		@"uploadedSize" : remote[@"uploaded_size"] ?: @0,
		@"remoteId" : TGFilesString(remote[@"id"]),
		@"uniqueId" : TGFilesString(remote[@"unique_id"]),
	};
}

NSDictionary *TGFileOfMessageContent(NSDictionary *content, long long preferredFileId) {
	if (![content isKindOfClass:NSDictionary.class])
		return nil;
	NSString *type = content[@"@type"];
	NSDictionary *file = nil;
	NSString *name = @"";
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessageDocument: {
			NSDictionary *doc = TGFilesDict(content[@"document"]);
			file = TGFilesDict(doc[@"document"]);
			name = TGFilesString(doc[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageVideo: {
			NSDictionary *video = TGFilesDict(content[@"video"]);
			file = TGFilesDict(video[@"video"]);
			name = TGFilesString(video[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageAudio: {
			NSDictionary *audio = TGFilesDict(content[@"audio"]);
			file = TGFilesDict(audio[@"audio"]);
			name = TGFilesString(audio[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageAnimation: {
			NSDictionary *animation = TGFilesDict(content[@"animation"]);
			file = TGFilesDict(animation[@"animation"]);
			name = TGFilesString(animation[@"file_name"]);
			break;
		}
		case TDMessageContentKindMessageVoiceNote: {
			file = TGFilesDict(TGFilesDict(content[@"voice_note"])[@"voice"]);
			break;
		}
		case TDMessageContentKindMessageVideoNote: {
			file = TGFilesDict(TGFilesDict(content[@"video_note"])[@"video"]);
			break;
		}
		case TDMessageContentKindMessagePhoto: {
			NSArray *sizes = TGFilesArray(TGFilesDict(content[@"photo"])[@"sizes"]);
			NSDictionary *photoFile = TGFilesDict([sizes lastObject][@"photo"]);
			NSDictionary *liveVideo = TGFilesDict(content[@"video"]);
			NSDictionary *liveVideoFile = TGFilesDict(liveVideo[@"video"]);
			if (preferredFileId && liveVideoFile &&
				[liveVideoFile[@"id"] longLongValue] == preferredFileId) {
				file = liveVideoFile;
				name = TGFilesString(liveVideo[@"file_name"]);
			} else {
				file = photoFile;
			}
			break;
		}
		case TDMessageContentKindMessageSticker: {
			NSDictionary *sticker = TGFilesDict(content[@"sticker"]);
			file = TGFilesDict(sticker[@"sticker"]);
			name = TGFilesString(sticker[@"emoji"]);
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
	if (!list.count)
		return nil;
	if (scale <= 0)
		scale = 1;
	CGFloat wanted = width * scale;

	NSDictionary *best = nil;
	NSInteger bestWidth = 0;
	NSDictionary *largest = nil;
	NSInteger largestWidth = -1;

	for (NSDictionary *size in list) {
		if (![size isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *file = TGFilesDict(size[@"photo"]);
		if (!file)
			continue;
		NSInteger sizeWidth = [size[@"width"] integerValue];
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
	NSDictionary *file = TGFilesDict(chosen[@"photo"]) ?: @{};
	NSDictionary *local = TGFilesDict(file[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(file[@"remote"]) ?: @{};
	return @{
		@"fileId" : file[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(remote[@"unique_id"]),
		@"width" : chosen[@"width"] ?: @0,
		@"height" : chosen[@"height"] ?: @0,
		@"type" : TGFilesString(chosen[@"type"]),
		@"path" : TGFilesString(local[@"path"]),
		@"isDownloaded" : local[@"is_downloading_completed"] ?: @NO,
	};
}

NSDictionary *TGDecodableThumbnail(NSDictionary *thumbnail) {
	NSDictionary *thumb = TGFilesDict(thumbnail);
	if (!thumb)
		return nil;
	NSString *format = TGFilesDict(thumb[@"format"])[@"@type"];
	if (![format isEqualToString:@"thumbnailFormatJpeg"] &&
		![format isEqualToString:@"thumbnailFormatPng"])
		return nil;

	NSDictionary *file = TGFilesDict(thumb[@"file"]);
	if (!file)
		return nil;
	NSDictionary *local = TGFilesDict(file[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(file[@"remote"]) ?: @{};
	return @{
		@"fileId" : file[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(remote[@"unique_id"]),
		@"width" : thumb[@"width"] ?: @0,
		@"height" : thumb[@"height"] ?: @0,
		@"type" : format ?: @"",
		@"path" : TGFilesString(local[@"path"]),
		@"isDownloaded" : local[@"is_downloading_completed"] ?: @NO,
	};
}
