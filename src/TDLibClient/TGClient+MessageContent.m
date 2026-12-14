#import "TGClient+ChatStore.h"
#import "TGMessageModel.h"
#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+Private.h"
#import "TGClient+MessageContent.h"
#import "TGClient+TDSenders.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TGClient+Notifications.h"
#import "TGFlattenMessageContent.h"
#import "TGFlattenMessages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"

static NSArray *TGMCArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static TDLinkPreviewOptions *TGMCDefaultLinkPreviewOptions(void) {
	return [[TDLinkPreviewOptions alloc] initWithIsDisabled:NO url:@"" forceSmallMedia:NO forceLargeMedia:NO showAboveText:NO];
}

TDTextEntity *TGCustomEmojiEntity(NSInteger offset, NSInteger length, long long customEmojiId) {
	return TGTypedEntityMake(offset, length, @{@"@type" : @"textEntityTypeCustomEmoji",
		@"custom_emoji_id" : [NSString stringWithFormat:@"%lld", customEmojiId]});
}

TDTextEntity *TGMentionNameEntity(NSInteger offset, NSInteger length, int64_t userId) {
	return TGTypedEntityMake(offset, length, @{@"@type" : @"textEntityTypeMentionName", @"user_id" : @(userId)});
}

@implementation TGClient (MessageContent)

static BOOL TGMCChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

- (TDSendMessage *)mc_sendRequestForChat:(int64_t)chatId
								  thread:(int64_t)threadId
					 directMessagesTopic:(int64_t)directMessagesTopicId
							  savedTopic:(int64_t)savedTopicId
								 content:(TDInputMessageContent *)content
								 replyTo:(int64_t)replyToId
								 options:(NSDictionary *)options {
	return [[TDSendMessage alloc] initWithChatId:chatId
										 topicId:TGTopicMessageTopic(threadId, directMessagesTopicId, 0, TGMCChatIsForum(self, chatId))
										 replyTo:TGMessagesReplyTo(replyToId, options[@"quoteText"],
													 options[@"quoteEntities"],
													 [options[@"quotePosition"] integerValue])
										 options:TGMsgSendOptions(options)
									 replyMarkup:nil
							 inputMessageContent:content];
}

- (void)mc_send:(TDInputMessageContent *)content
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *message, TDError *error))completion {
	[self sendFunction:[self mc_sendRequestForChat:chatId
											thread:threadId
							   directMessagesTopic:directMessagesTopicId
										savedTopic:savedTopicId
										   content:content
										   replyTo:replyToId
										   options:options]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (error)
				NSLog(@"TGClient: send rejected: %d %@", error.code, error.message);
			if (completion)
				completion(result, error);
		}];
}

- (void)mc_parse:(NSString *)text completion:(void (^)(TDFormattedText *formatted))completion {
	if (!text.length) {
		if (completion)
			completion(TGMessagesFormattedText(@"", nil));
		return;
	}
	[self sendFunction:[[TDParseMarkdown alloc] initWithText:TGMessagesFormattedText(text, nil)]
		typedCompletion:^(TDFormattedText *result, TDError *error) {
			if (!completion)
				return;
			if (error || !result.text.length) {
				completion(TGMessagesFormattedText(text, nil));
				return;
			}
			completion(result);
		}];
}

#pragma mark - text entities

- (void)parseMarkdown:(NSString *)text
		   completion:(void (^)(NSString *, NSArray *))completion {
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		if (completion)
			completion(formatted.text,
				formatted.entities);
	}];
}

- (void)formattedTextFromMarkdown:(NSString *)text
					   completion:(void (^)(NSString *, NSArray *))completion {
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		if (completion)
			completion(formatted.text,
				formatted.entities);
	}];
}

- (void)sendMarkdown:(NSString *)text
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId {
	if (!text.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted
															linkPreviewOptions:nil
																	clearDraft:NO];
		[strongSelf sendFunction:[strongSelf mc_sendRequestForChat:chatId
															thread:threadId
											   directMessagesTopic:directMessagesTopicId
														savedTopic:savedTopicId
														   content:content
														   replyTo:replyToId
														   options:nil]
				 typedCompletion:nil];
	}];
}

static void TGMCSendEditCaptionRequest(TGClient *client, int64_t messageId, int64_t chatId,
	TDFormattedText *formattedCaption, BOOL showCaptionAboveMedia, void (^completion)(BOOL)) {
	[client sendFunction:[[TDEditMessageCaption alloc] initWithChatId:chatId
															messageId:messageId
														  replyMarkup:nil
															  caption:formattedCaption
												showCaptionAboveMedia:showCaptionAboveMedia]
		 typedCompletion:^(TDMessage *result, TDError *error) {
			 if (completion)
				 completion(error == nil);
		 }];
}

- (void)editCaptionOfMessage:(int64_t)messageId
					  inChat:(int64_t)chatId
					 caption:(NSString *)caption
					entities:(NSArray *)entities
	   showCaptionAboveMedia:(BOOL)showCaptionAboveMedia
				  completion:(void (^)(BOOL))completion {
	if (entities.count > 0) {
		TGMCSendEditCaptionRequest(self, messageId, chatId, TGMessagesFormattedText(caption, entities),
			showCaptionAboveMedia, completion);
		return;
	}

	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		TGMCSendEditCaptionRequest(strongSelf, messageId, chatId, formatted, showCaptionAboveMedia,
			completion);
	}];
}

- (void)editMessageWithMarkdown:(int64_t)messageId
						 inChat:(int64_t)chatId
						   text:(NSString *)text
			 linkPreviewOptions:(NSDictionary *)linkPreviewOptions
					 completion:(void (^)(BOOL))completion {
	__weak TGClient *weakSelf = self;
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		TDLinkPreviewOptions *preview = [TDLinkPreviewOptions objectWithJSON:linkPreviewOptions] ?: TGMCDefaultLinkPreviewOptions();
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted
															linkPreviewOptions:preview
																	clearDraft:NO];
		[strongSelf sendFunction:[[TDEditMessageText alloc] initWithChatId:chatId
																 messageId:messageId
															   replyMarkup:nil
													   inputMessageContent:content]
				 typedCompletion:^(TDMessage *result, TDError *error) {
					 if (completion)
						 completion(error == nil);
				 }];
	}];
}

- (void)actualAuthorOfMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^)(NSString *name, int64_t userId))completion {
	[self tdGetMessageAuthorWithChatId:chatId messageId:messageId completion:^(TDUser *user, TDError *error) {
		if (!completion)
			return;
		if (error || !user) {
			completion(nil, 0);
			return;
		}

		int64_t userId = user.identifier;
		NSString *name = [[NSString stringWithFormat:@"%@ %@", user.firstName, user.lastName]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		if (userId && name.length) {
			[self capUserRegistriesIfNeeded];
			self.usersById[@(userId)] = name;
			self.userRecordsById[@(userId)] = user;
		}
		completion(name.length ? name : nil, userId);
	}];
}

#pragma mark - inspecting media

- (void)hasMediaForMessage:(int64_t)messageId
					inChat:(int64_t)chatId
				completion:(void (^)(BOOL))completion {
	[self request:@{@"@type" : @"getMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			completion(!TGResultIsError(result) && TGMCHasMediaInfo(result));
		}];
}

- (NSString *)placeholderTextForContentKind:(NSString *)kind {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessageExpiredPhoto:
			return TGStr_Message_ImageExpired();
		case TDMessageContentKindMessageExpiredVideo:
			return TGStr_Message_VideoExpired();
		case TDMessageContentKindMessageExpiredVoiceNote:
			return TGStr_Message_VoiceMessageExpired();
		case TDMessageContentKindMessageExpiredVideoNote:
			return TGStr_Message_VideoMessageExpired();
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
			return TGStr_Conversation_UnsupportedMediaPlaceholder();
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindUnknown:
			break;
	}
	return nil;
}

#pragma mark - sending media

- (void)sendVenueWithTitle:(NSString *)title
				   address:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
					toChat:(int64_t)chatId
				   replyTo:(int64_t)replyToId
				   options:(NSDictionary *)options {
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0];
	TDVenue *venue = [[TDVenue alloc] initWithLocation:location
												 title:title
											   address:address
											  provider:@""
											identifier:@""
												  type:@""];
	[self mc_send:[[TDInputMessageVenue alloc] initWithVenue:venue]
					 toChat:chatId
					 thread:0
		directMessagesTopic:0
				 savedTopic:0
					replyTo:replyToId
					options:options
				 completion:nil];
}

- (void)sendLiveLocationWithLatitude:(double)latitude
						   longitude:(double)longitude
							 heading:(NSInteger)heading
							accuracy:(double)accuracy
							  period:(NSInteger)period
							  toChat:(int64_t)chatId
							 replyTo:(int64_t)replyToId
						  completion:(void (^)(TDMessage *, TDError *))completion {
	NSInteger safePeriod = period;
	if (safePeriod < 60)
		safePeriod = 60;
	if (safePeriod > 86400)
		safePeriod = 86400;
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:accuracy];
	TDLiveLocation *liveLocation = [[TDLiveLocation alloc] initWithLocation:location
																 livePeriod:(int32_t)safePeriod
																	heading:(int32_t)heading
													   proximityAlertRadius:0];
	[self mc_send:[[TDInputMessageLiveLocation alloc] initWithLocation:liveLocation]
					 toChat:chatId
					 thread:0
		directMessagesTopic:0
				 savedTopic:0
					replyTo:replyToId
					options:nil
				 completion:completion];
}

- (void)updateLiveLocation:(int64_t)messageId
					inChat:(int64_t)chatId
				  latitude:(double)latitude
				 longitude:(double)longitude
				   heading:(NSInteger)heading
				  accuracy:(double)accuracy
				completion:(void (^)(BOOL ok, NSInteger errorCode))completion {
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:accuracy];
	TDLiveLocation *liveLocation = [[TDLiveLocation alloc] initWithLocation:location
																 livePeriod:0
																	heading:(int32_t)heading
													   proximityAlertRadius:0];
	[self sendFunction:[[TDEditMessageLiveLocation alloc] initWithChatId:chatId
															   messageId:messageId
															 replyMarkup:nil
																location:liveLocation]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (completion)
				completion(error == nil, error ? error.code : 0);
		}];
}

- (void)stopLiveLocation:(int64_t)messageId
				  inChat:(int64_t)chatId
			  completion:(void (^)(BOOL ok, NSInteger errorCode))completion {
	[self sendFunction:[[TDEditMessageLiveLocation alloc] initWithChatId:chatId
															   messageId:messageId
															 replyMarkup:nil
																location:nil]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (completion)
				completion(error == nil, error ? error.code : 0);
		}];
}

- (void)sendDice:(NSString *)emoji
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId {
	TDInputMessageDice *dice = [[TDInputMessageDice alloc] initWithEmoji:emoji.length ? emoji : @"\U0001F3B2"
															  clearDraft:NO];
	[self mc_send:dice
					 toChat:chatId
					 thread:threadId
		directMessagesTopic:directMessagesTopicId
				 savedTopic:savedTopicId
					replyTo:0
					options:nil
				 completion:nil];
}

#pragma mark - polls

- (void)votersForPollOption:(NSInteger)optionIndex
				  ofMessage:(int64_t)messageId
					 inChat:(int64_t)chatId
					 offset:(NSInteger)offset
					  limit:(NSInteger)limit
				 completion:(void (^)(BOOL, NSArray *, NSInteger))completion {
	__weak TGClient *weakSelf = self;
	[self tdGetPollVotersWithChatId:chatId
								messageId:messageId
								 optionId:(int32_t)optionIndex
								   offset:(int32_t)(offset > 0 ? offset : 0)
									limit:(int32_t)(limit > 0 ? limit : 50)
							   completion:^(TDPollVoters *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, @[], 0);
			return;
		}
		TGClient *strongSelf = weakSelf;
		NSMutableArray *out = [NSMutableArray array];
		for (TDPollVoter *voter in result.voters) {
			int64_t senderId = TGPollVoterId(voter);
			NSString *name = TGPollVoterIsChat(voter)
				? [strongSelf titleForChatId:senderId]
				: [strongSelf nameForUserId:senderId];
			if (!name.length)
				name = TGStr_Chat_UnknownVoter();
			[out addObject:@{@"id" : @(senderId),
				@"name" : name}];
		}
		completion(YES, out, result.totalCount);
	}];
}

#pragma mark - odds and ends

- (void)translateMessage:(int64_t)messageId
				  inChat:(int64_t)chatId
			  toLanguage:(NSString *)languageCode
			  completion:(void (^)(NSString *))completion {
	if (!languageCode.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self tdTranslateMessageTextWithChatId:chatId messageId:messageId toLanguageCode:languageCode tone:@"" completion:^(TDFormattedText *result, TDError *error) {
		if (!completion)
			return;
		completion((error || !result.text.length) ? nil : result.text);
	}];
}

- (void)mapThumbnailForLatitude:(double)latitude
					  longitude:(double)longitude
						   zoom:(NSInteger)zoom
						  width:(NSInteger)width
						 height:(NSInteger)height
						  scale:(NSInteger)scale
						 inChat:(int64_t)chatId
					 completion:(void (^)(TDFile *, TDError *))completion {
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0];
	[self tdGetMapThumbnailFileWithLocation:location
											 zoom:(int32_t)zoom
											width:(int32_t)width
										   height:(int32_t)height
											scale:(int32_t)scale
										   chatId:chatId
									   completion:^(TDFile *file, TDError *error) {
		if (completion)
			completion(file, error);
	}];
}

@end
