#import "TGBotDerivation.h"
#import "TGBotAdminRights.h"
#import "TDAnimation.h"
#import "TDAudio.h"
#import "TDBotCommand.h"
#import "TDBotInfo.h"
#import "TDBotMenuButton.h"
#import "TDBotVerificationParameters.h"
#import "TDCallbackQueryAnswer.h"
#import "TDChat.h"
#import "TDChatAdministratorRights.h"
#import "TDChatType.h"
#import "TDChatTypeBasicGroup.h"
#import "TDChatTypePrivate.h"
#import "TDChatTypeSupergroup.h"
#import "TDContact.h"
#import "TDDocument.h"
#import "TDFile.h"
#import "TDFormattedText.h"
#import "TDGame.h"
#import "TDInlineQueryResult.h"
#import "TDInlineQueryResultAnimation.h"
#import "TDInlineQueryResultArticle.h"
#import "TDInlineQueryResultAudio.h"
#import "TDInlineQueryResultContact.h"
#import "TDInlineQueryResultDocument.h"
#import "TDInlineQueryResultGame.h"
#import "TDInlineQueryResultLocation.h"
#import "TDInlineQueryResultPhoto.h"
#import "TDInlineQueryResultSticker.h"
#import "TDInlineQueryResultVenue.h"
#import "TDInlineQueryResultVideo.h"
#import "TDInlineQueryResultVoiceNote.h"
#import "TDInlineQueryResults.h"
#import "TDInlineQueryResultsButton.h"
#import "TDInlineQueryResultsButtonType.h"
#import "TDInlineQueryResultsButtonTypeStartBot.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypeBotAddToChannel.h"
#import "TDInternalLinkTypeBotStart.h"
#import "TDInternalLinkTypeBotStartInGroup.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDPhoto.h"
#import "TDPhotoSize.h"
#import "TDSticker.h"
#import "TDThumbnail.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"
#import "TDUsernames.h"
#import "TDVenue.h"
#import "TDVideo.h"
#import "TDVoiceNote.h"

static NSString *TGBotText(NSString *value) {
	return value ?: @"";
}

static NSNumber *TGBotFileId(TDFile *file) {
	return file ? @(file.identifier) : nil;
}

static NSNumber *TGBotPhotoFileId(TDPhoto *photo) {
	return TGBotFileId(photo.sizes.lastObject.photo);
}

static NSNumber *TGBotThumbnailFileId(TDThumbnail *thumbnail) {
	return TGBotFileId(thumbnail.file);
}

static NSDictionary *TGBotInlineResultInfo(TDInlineQueryResult *result) {
	NSString *identifier = @"";
	NSString *title = @"";
	NSString *description = @"";
	NSString *kind = @"article";
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	NSNumber *thumbId = nil;
	NSNumber *fileId = nil;

	switch (result.kind) {
		case TDInlineQueryResultKindInlineQueryResultArticle: {
			TDInlineQueryResultArticle *article = (TDInlineQueryResultArticle *)result;
			identifier = article.identifier;
			title = TGBotText(article.title);
			description = TGBotText(article.descriptionValue);
			out[@"url"] = TGBotText(article.url);
			thumbId = TGBotThumbnailFileId(article.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultPhoto: {
			TDInlineQueryResultPhoto *photo = (TDInlineQueryResultPhoto *)result;
			identifier = photo.identifier;
			title = TGBotText(photo.title);
			description = TGBotText(photo.descriptionValue);
			kind = @"photo";
			fileId = TGBotPhotoFileId(photo.photo);
			thumbId = fileId;
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultSticker: {
			TDInlineQueryResultSticker *sticker = (TDInlineQueryResultSticker *)result;
			identifier = sticker.identifier;
			title = TGBotText(sticker.sticker.emoji);
			kind = @"sticker";
			fileId = TGBotFileId(sticker.sticker.sticker);
			thumbId = TGBotThumbnailFileId(sticker.sticker.thumbnail) ?: fileId;
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultAnimation: {
			TDInlineQueryResultAnimation *animation = (TDInlineQueryResultAnimation *)result;
			identifier = animation.identifier;
			title = TGBotText(animation.title);
			kind = @"animation";
			fileId = TGBotFileId(animation.animation.animation);
			thumbId = TGBotThumbnailFileId(animation.animation.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVideo: {
			TDInlineQueryResultVideo *video = (TDInlineQueryResultVideo *)result;
			identifier = video.identifier;
			title = TGBotText(video.title);
			description = TGBotText(video.descriptionValue);
			kind = @"video";
			fileId = TGBotFileId(video.video.video);
			thumbId = TGBotThumbnailFileId(video.video.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultAudio: {
			TDInlineQueryResultAudio *audio = (TDInlineQueryResultAudio *)result;
			identifier = audio.identifier;
			title = TGBotText(audio.audio.title);
			description = TGBotText(audio.audio.performer);
			kind = @"audio";
			fileId = TGBotFileId(audio.audio.audio);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVoiceNote: {
			TDInlineQueryResultVoiceNote *voice = (TDInlineQueryResultVoiceNote *)result;
			identifier = voice.identifier;
			title = TGBotText(voice.title);
			kind = @"voiceNote";
			fileId = TGBotFileId(voice.voiceNote.voice);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultDocument: {
			TDInlineQueryResultDocument *document = (TDInlineQueryResultDocument *)result;
			identifier = document.identifier;
			title = TGBotText(document.title);
			description = TGBotText(document.descriptionValue);
			kind = @"document";
			fileId = TGBotFileId(document.document.document);
			thumbId = TGBotThumbnailFileId(document.document.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultLocation: {
			TDInlineQueryResultLocation *location = (TDInlineQueryResultLocation *)result;
			identifier = location.identifier;
			title = TGBotText(location.title);
			kind = @"location";
			thumbId = TGBotThumbnailFileId(location.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVenue: {
			TDInlineQueryResultVenue *venue = (TDInlineQueryResultVenue *)result;
			identifier = venue.identifier;
			title = TGBotText(venue.venue.title);
			description = TGBotText(venue.venue.address);
			kind = @"venue";
			thumbId = TGBotThumbnailFileId(venue.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultContact: {
			TDInlineQueryResultContact *contact = (TDInlineQueryResultContact *)result;
			identifier = contact.identifier;
			title = [NSString stringWithFormat:@"%@ %@",
				TGBotText(contact.contact.firstName), TGBotText(contact.contact.lastName)];
			description = TGBotText(contact.contact.phoneNumber);
			kind = @"contact";
			thumbId = TGBotThumbnailFileId(contact.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultGame: {
			TDInlineQueryResultGame *game = (TDInlineQueryResultGame *)result;
			identifier = game.identifier;
			title = TGBotText(game.game.title);
			description = TGBotText(game.game.descriptionValue);
			kind = @"game";
			thumbId = TGBotPhotoFileId(game.game.photo);
			break;
		}
		default:
			break;
	}

	out[@"id"] = identifier;
	out[@"title"] = title;
	out[@"description"] = description;
	out[@"kind"] = kind;
	if (thumbId)
		out[@"thumbId"] = thumbId;
	if (fileId)
		out[@"fileId"] = fileId;
	return out;
}

NSArray *TGBotCommandsFromList(NSArray<TDBotCommand *> *commands) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDBotCommand *command in commands) {
		[out addObject:@{
			@"command" : TGBotText(command.command),
			@"description" : TGBotText(command.descriptionValue),
			@"isEphemeral" : @(command.isEphemeral),
		}];
	}
	return out;
}

NSDictionary *TGBotInfoFromFullInfo(TDUserFullInfo *full) {
	TDBotInfo *info = full.botInfo;
	if (!info)
		return nil;
	return @{
		@"description" : TGBotText(info.descriptionValue),
		@"shortDescription" : TGBotText(info.shortDescription),
		@"commands" : TGBotCommandsFromList(info.commands),
		@"menuButtonText" : TGBotText(info.menuButton.text),
		@"menuButtonUrl" : TGBotText(info.menuButton.url),
	};
}

NSDictionary *TGBotVerificationParameters(TDBotVerificationParameters *parameters) {
	if (!parameters)
		return nil;
	return @{
		@"organizationName" : TGBotText(parameters.organizationName),
		@"canSetCustomDescription" : @(parameters.canSetCustomDescription),
		@"defaultCustomDescription" : TGBotText(parameters.defaultCustomDescription.text),
	};
}

NSDictionary *TGBotAdminRightsDictionary(TDChatAdministratorRights *rights) {
	if (!rights)
		return @{};
	return @{
		@"can_manage_chat" : @(rights.canManageChat),
		@"can_change_info" : @(rights.canChangeInfo),
		@"can_post_messages" : @(rights.canPostMessages),
		@"can_edit_messages" : @(rights.canEditMessages),
		@"can_delete_messages" : @(rights.canDeleteMessages),
		@"can_invite_users" : @(rights.canInviteUsers),
		@"can_restrict_members" : @(rights.canRestrictMembers),
		@"can_pin_messages" : @(rights.canPinMessages),
		@"can_manage_topics" : @(rights.canManageTopics),
		@"can_promote_members" : @(rights.canPromoteMembers),
		@"can_manage_video_chats" : @(rights.canManageVideoChats),
		@"can_post_stories" : @(rights.canPostStories),
		@"can_edit_stories" : @(rights.canEditStories),
		@"can_delete_stories" : @(rights.canDeleteStories),
		@"can_manage_direct_messages" : @(rights.canManageDirectMessages),
		@"can_manage_tags" : @(rights.canManageTags),
		@"is_anonymous" : @(rights.isAnonymous),
	};
}

TDChatAdministratorRights *TGBotAdminRightsRequest(NSDictionary *rights) {
	NSDictionary *normalised = TGBotAdminRightsNormalised(rights);
	return [[TDChatAdministratorRights alloc] initWithCanManageChat:[normalised[@"can_manage_chat"] boolValue]
		canChangeInfo:[normalised[@"can_change_info"] boolValue]
		canPostMessages:[normalised[@"can_post_messages"] boolValue]
		canEditMessages:[normalised[@"can_edit_messages"] boolValue]
		canDeleteMessages:[normalised[@"can_delete_messages"] boolValue]
		canInviteUsers:[normalised[@"can_invite_users"] boolValue]
		canRestrictMembers:[normalised[@"can_restrict_members"] boolValue]
		canPinMessages:[normalised[@"can_pin_messages"] boolValue]
		canManageTopics:[normalised[@"can_manage_topics"] boolValue]
		canPromoteMembers:[normalised[@"can_promote_members"] boolValue]
		canManageVideoChats:[normalised[@"can_manage_video_chats"] boolValue]
		canPostStories:[normalised[@"can_post_stories"] boolValue]
		canEditStories:[normalised[@"can_edit_stories"] boolValue]
		canDeleteStories:[normalised[@"can_delete_stories"] boolValue]
		canManageDirectMessages:[normalised[@"can_manage_direct_messages"] boolValue]
		canManageTags:[normalised[@"can_manage_tags"] boolValue]
		canSendWelcomeMessages:NO
		isAnonymous:[normalised[@"is_anonymous"] boolValue]];
}

NSDictionary *TGBotStartLinkInfo(TDInternalLinkType *type) {
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeBotStart: {
			TDInternalLinkTypeBotStart *start = (TDInternalLinkTypeBotStart *)type;
			return @{
				@"username" : TGBotText(start.botUsername),
				@"parameter" : TGBotText(start.startParameter),
				@"inGroup" : @NO,
				@"inChannel" : @NO,
				@"administratorRights" : @{},
				@"autostart" : start.autostart ? @YES : @NO,
			};
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup: {
			TDInternalLinkTypeBotStartInGroup *group = (TDInternalLinkTypeBotStartInGroup *)type;
			return @{
				@"username" : TGBotText(group.botUsername),
				@"parameter" : TGBotText(group.startParameter),
				@"inGroup" : @YES,
				@"inChannel" : @NO,
				@"administratorRights" : TGBotAdminRightsDictionary(group.administratorRights),
				@"autostart" : @NO,
			};
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotAddToChannel: {
			TDInternalLinkTypeBotAddToChannel *channel = (TDInternalLinkTypeBotAddToChannel *)type;
			return @{
				@"username" : TGBotText(channel.botUsername),
				@"parameter" : @"",
				@"inGroup" : @NO,
				@"inChannel" : @YES,
				@"administratorRights" : TGBotAdminRightsDictionary(channel.administratorRights),
				@"autostart" : @NO,
			};
		}
		default:
			return nil;
	}
}

NSDictionary *TGBotInlineQueryResults(TDInlineQueryResults *results) {
	NSMutableArray *list = [NSMutableArray array];
	for (TDInlineQueryResult *entry in results.results)
		[list addObject:TGBotInlineResultInfo(entry)];

	TDInlineQueryResultsButtonType *buttonType = results.button.type;
	BOOL startBot = buttonType && buttonType.kind == TDInlineQueryResultsButtonTypeKindInlineQueryResultsButtonTypeStartBot;
	TDInlineQueryResultsButtonTypeStartBot *startType = startBot ? (TDInlineQueryResultsButtonTypeStartBot *)buttonType : nil;
	return @{
		@"queryId" : @(results.inlineQueryId),
		@"nextOffset" : TGBotText(results.nextOffset),
		@"buttonText" : startBot ? TGBotText(results.button.text) : @"",
		@"buttonParameter" : startBot ? TGBotText(startType.parameter) : @"",
		@"results" : list,
	};
}

NSDictionary *TGBotUserSummary(TDUser *user) {
	NSString *full = [NSString stringWithFormat:@"%@ %@", TGBotText(user.firstName), TGBotText(user.lastName)];
	return @{
		@"id" : @(user.identifier),
		@"name" : [full stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]],
		@"username" : TGBotUsername(user),
	};
}

NSString *TGBotUsername(TDUser *user) {
	return TGBotText(user.usernames.activeUsernames.firstObject);
}

NSDictionary *TGBotVerificationTarget(TDChat *chat) {
	TDChatType *type = chat.type;
	if (!type)
		return nil;
	NSString *title = TGBotText(chat.title);
	switch (type.kind) {
		case TDChatTypeKindChatTypePrivate: {
			int64_t userId = ((TDChatTypePrivate *)type).userId;
			if (userId == 0)
				return nil;
			return @{@"targetId" : @(userId), @"isChat" : @NO, @"displayName" : title};
		}
		case TDChatTypeKindChatTypeSupergroup:
		case TDChatTypeKindChatTypeBasicGroup: {
			if (chat.identifier == 0)
				return nil;
			return @{@"targetId" : @(chat.identifier), @"isChat" : @YES, @"displayName" : title};
		}
		default:
			return nil;
	}
}

TDMessageSender *TGBotVerifiedSender(int64_t targetId, BOOL isChat) {
	if (isChat)
		return [[TDMessageSenderChat alloc] initWithChatId:targetId];
	return [[TDMessageSenderUser alloc] initWithUserId:targetId];
}

NSDictionary *TGBotCallbackAnswer(TDCallbackQueryAnswer *answer) {
	if (!answer)
		return nil;
	return @{
		@"text" : TGBotText(answer.text),
		@"showAlert" : @(answer.showAlert),
		@"url" : TGBotText(answer.url),
	};
}
