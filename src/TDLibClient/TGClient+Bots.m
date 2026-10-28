#import "TGBotAdminRights.h"
#import "TGBase64.h"
#import "TGClient+ChatState.h"
#import "TGMessageReply.h"
#import "TGClient+Bots.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGBotDerivation.h"
#import "TGFlattenBots.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageTopic.h"
#import "TDBotCommands.h"
#import "TDBotInfo.h"
#import "TDBasicGroupFullInfo.h"
#import "TDBotWriteAccessAllowReason.h"
#import "TDCallbackQueryAnswer.h"
#import "TDCallbackQueryPayload.h"
#import "TDCallbackQueryPayloadData.h"
#import "TDCallbackQueryPayloadDataWithPassword.h"
#import "TDChat.h"
#import "TDChatMemberStatus.h"
#import "TDChatMemberStatusAdministrator.h"
#import "TDChatType.h"
#import "TDChatTypeBasicGroup.h"
#import "TDChatTypePrivate.h"
#import "TDChatTypeSupergroup.h"
#import "TDError.h"
#import "TDInlineKeyboardButtonType.h"
#import "TDInlineQueryResults.h"
#import "TDInternalLinkType.h"
#import "TDKeyboardButtonSourceMessage.h"
#import "TDKeyboardButtonType.h"
#import "TDMessage.h"
#import "TDMessageContent.h"
#import "TDMessageSenderUser.h"
#import "TDOk.h"
#import "TDReplyMarkup.h"
#import "TDSupergroupFullInfo.h"
#import "TDTargetChat.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"
#import "TDUsers.h"
#import "TDAddChatMember.h"
#import "TDAllowBotToSendMessages.h"
#import "TDCanBotSendMessages.h"
#import "TDGetBasicGroupFullInfo.h"
#import "TDGetBotSimilarBots.h"
#import "TDGetCallbackQueryAnswer.h"
#import "TDGetChat.h"
#import "TDGetInlineQueryResults.h"
#import "TDGetInternalLinkType.h"
#import "TDGetRecentInlineBots.h"
#import "TDGetSupergroupFullInfo.h"
#import "TDGetUser.h"
#import "TDGetUserFullInfo.h"
#import "TDOpenBotSimilarBot.h"
#import "TDRemoveMessageSenderBotVerification.h"
#import "TDSearchPublicChat.h"
#import "TDSendBotStartMessage.h"
#import "TDSendInlineQueryResultMessage.h"
#import "TDSetChatMemberStatus.h"
#import "TDSetMessageSenderBotVerification.h"
#import "TDShareChatWithBot.h"
#import "TDShareUsersWithBot.h"
#import "TDUpgradeBasicGroupChatToSupergroupChat.h"

static NSMutableSet *TGBotStartLinksInFlight = nil;

static NSDictionary *TGBDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGBArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSString *TGBString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGBNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @0;
}

static BOOL TGBotsChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

static TDError *TGBotsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static int64_t TGBotPrivateUserId(TDChat *chat) {
	TDChatType *type = chat.type;
	if (!type || type.kind != TDChatTypeKindChatTypePrivate)
		return 0;
	return ((TDChatTypePrivate *)type).userId;
}

@implementation TGClient (Bots)

#pragma mark - keyboards

- (NSDictionary *)tgb_inlineButton:(NSDictionary *)raw {
	NSDictionary *button = TGBDict(raw);
	if (!button)
		return nil;

	NSDictionary *type = TGBDict(button[@"type"]);
	NSString *kindName = TGBString(type[@"@type"]);
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"text"] = TGBString(button[@"text"]);
	out[@"kind"] = @"unsupported";

	switch (TDInlineKeyboardButtonTypeKindForTypeName(kindName)) {
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeUrl: {
			out[@"kind"] = @"url";
			out[@"url"] = TGBString(type[@"url"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeLoginUrl: {
			out[@"kind"] = @"loginUrl";
			out[@"url"] = TGBString(type[@"url"]);
			out[@"buttonId"] = TGBNumber(type[@"id"]);
			out[@"forwardText"] = TGBString(type[@"forward_text"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeWebApp: {
			out[@"kind"] = @"webApp";
			out[@"url"] = TGBString(type[@"url"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeCallback: {
			out[@"kind"] = @"callback";
			out[@"data"] = TGBString(type[@"data"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeCallbackWithPassword: {
			out[@"kind"] = @"callbackWithPassword";
			out[@"data"] = TGBString(type[@"data"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeCallbackGame: {
			out[@"kind"] = @"callbackGame";
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeSwitchInline: {
			NSString *target = TGBString(TGBDict(type[@"target_chat"])[@"@type"]);
			out[@"kind"] = @"switchInline";
			out[@"query"] = TGBString(type[@"query"]);
			TDTargetChatKind targetKind = TDTargetChatKindForTypeName(target);
			if (targetKind == TDTargetChatKindTargetChatCurrent)
				out[@"target"] = @"current";
			else if (targetKind == TDTargetChatKindTargetChatInternalLink)
				out[@"target"] = @"link";
			else
				out[@"target"] = @"chosen";
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeUser: {
			out[@"kind"] = @"user";
			out[@"userId"] = TGBNumber(type[@"user_id"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeCopyText: {
			out[@"kind"] = @"copyText";
			out[@"copyText"] = TGBString(type[@"text"]);
			break;
		}
		case TDInlineKeyboardButtonTypeKindInlineKeyboardButtonTypeBuy: {
			out[@"kind"] = @"buy";
			break;
		}
		default:
			break;
	}

	return out;
}

- (NSArray *)inlineKeyboardRowsForMessage:(NSDictionary *)message {
	NSDictionary *markup = TGBMarkup(message);
	if (TDReplyMarkupKindForTypeName(TGBString(markup[@"@type"])) != TDReplyMarkupKindReplyMarkupInlineKeyboard)
		return nil;

	NSMutableArray *rows = [NSMutableArray array];
	for (id rawRow in TGBArray(markup[@"rows"])) {
		NSMutableArray *row = [NSMutableArray array];
		for (id rawButton in TGBArray(rawRow)) {
			NSDictionary *button = [self tgb_inlineButton:rawButton];
			if (button)
				[row addObject:button];
		}
		if (row.count > 0)
			[rows addObject:row];
	}
	return rows.count > 0 ? rows : nil;
}

- (NSDictionary *)tgb_replyButton:(NSDictionary *)raw {
	NSDictionary *button = TGBDict(raw);
	if (!button)
		return nil;

	NSDictionary *type = TGBDict(button[@"type"]);
	NSString *kindName = TGBString(type[@"@type"]);
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"text"] = TGBString(button[@"text"]);
	out[@"kind"] = @"unsupported";

	switch (TDKeyboardButtonTypeKindForTypeName(kindName)) {
		case TDKeyboardButtonTypeKindKeyboardButtonTypeText: {
			out[@"kind"] = @"text";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestPhoneNumber: {
			out[@"kind"] = @"requestPhoneNumber";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestLocation: {
			out[@"kind"] = @"requestLocation";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestPoll: {
			out[@"kind"] = @"requestPoll";
			out[@"forceQuiz"] = TGBNumber(type[@"force_quiz"]);
			out[@"forceRegular"] = TGBNumber(type[@"force_regular"]);
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestUsers: {
			out[@"kind"] = @"requestUsers";
			out[@"buttonId"] = TGBNumber(type[@"id"]);
			out[@"maxQuantity"] = TGBNumber(type[@"max_quantity"]);
			out[@"userIsBot"] = [TGBNumber(type[@"restrict_user_is_bot"]) boolValue]
				? TGBNumber(type[@"user_is_bot"])
				: @NO;
			out[@"userIsPremium"] = [TGBNumber(type[@"restrict_user_is_premium"]) boolValue]
				? TGBNumber(type[@"user_is_premium"])
				: @NO;
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestChat: {
			out[@"kind"] = @"requestChat";
			out[@"buttonId"] = TGBNumber(type[@"id"]);
			out[@"chatIsChannel"] = TGBNumber(type[@"chat_is_channel"]);
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeWebApp: {
			out[@"kind"] = @"webApp";
			out[@"url"] = TGBString(type[@"url"]);
			break;
		}
		default:
			break;
	}

	return out;
}

- (NSDictionary *)replyKeyboardForMessage:(NSDictionary *)message {
	NSDictionary *markup = TGBMarkup(message);
	NSString *kind = TGBString(markup[@"@type"]);

	if (TDReplyMarkupKindForTypeName(kind) == TDReplyMarkupKindReplyMarkupRemoveKeyboard)
		return @{@"mode" : @"remove", @"rows" : @[], @"resize" : @NO, @"oneTime" : @NO, @"persistent" : @NO, @"placeholder" : @""};

	if (TDReplyMarkupKindForTypeName(kind) == TDReplyMarkupKindReplyMarkupForceReply)
		return @{@"mode" : @"forceReply", @"rows" : @[], @"resize" : @NO, @"oneTime" : @NO, @"persistent" : @NO, @"placeholder" : TGBString(markup[@"input_field_placeholder"])};

	if (TDReplyMarkupKindForTypeName(kind) != TDReplyMarkupKindReplyMarkupShowKeyboard)
		return nil;

	NSMutableArray *rows = [NSMutableArray array];
	for (id rawRow in TGBArray(markup[@"rows"])) {
		NSMutableArray *row = [NSMutableArray array];
		for (id rawButton in TGBArray(rawRow)) {
			NSDictionary *button = [self tgb_replyButton:rawButton];
			if (button)
				[row addObject:button];
		}
		if (row.count > 0)
			[rows addObject:row];
	}

	return @{
		@"mode" : @"show",
		@"rows" : rows,
		@"resize" : TGBNumber(markup[@"resize_keyboard"]),
		@"oneTime" : TGBNumber(markup[@"one_time"]),
		@"persistent" : TGBNumber(markup[@"is_persistent"]),
		@"placeholder" : TGBString(markup[@"input_field_placeholder"]),
	};
}

- (void)shareUsers:(NSArray *)userIds
	 withBotButton:(NSInteger)buttonId
			inChat:(int64_t)chatId
		   message:(int64_t)messageId
		completion:(void (^)(TDError *))completion {
	TDKeyboardButtonSourceMessage *source = [[TDKeyboardButtonSourceMessage alloc] initWithChatId:chatId messageId:messageId];
	[self sendFunction:[[TDShareUsersWithBot alloc] initWithSource:source
														  buttonId:(int32_t)buttonId
													 sharedUserIds:userIds ?: @[]
														 onlyCheck:NO]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)shareChat:(int64_t)sharedChatId
	withBotButton:(NSInteger)buttonId
		   inChat:(int64_t)chatId
		  message:(int64_t)messageId
	   completion:(void (^)(TDError *))completion {
	TDKeyboardButtonSourceMessage *source = [[TDKeyboardButtonSourceMessage alloc] initWithChatId:chatId messageId:messageId];
	[self sendFunction:[[TDShareChatWithBot alloc] initWithSource:source
														 buttonId:(int32_t)buttonId
													 sharedChatId:sharedChatId
														onlyCheck:NO]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - callback buttons

- (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				 completion:(void (^)(NSDictionary *, TDError *))completion {
	[self pressCallbackButton:button inChat:chatId message:messageId
					 password:nil
				   completion:completion];
}

- (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				   password:(NSString *)password
				 completion:(void (^)(NSDictionary *, TDError *))completion {
	NSDictionary *b = TGBDict(button);
	NSString *kind = TGBString(b[@"kind"]);
	NSString *data = TGBString(b[@"data"]);
	if ([kind isEqualToString:@"callbackGame"] || data.length == 0) {
		if (completion)
			completion(nil, nil);
		return;
	}

	NSData *bytes = TGBase64Decode(data);
	if (!bytes) {
		if (completion)
			completion(nil, TGBotsFailure(@"invalidCallbackData"));
		return;
	}

	TDCallbackQueryPayload *payload = password.length > 0
		? [[TDCallbackQueryPayloadDataWithPassword alloc] initWithPassword:password data:bytes]
		: [[TDCallbackQueryPayloadData alloc] initWithData:bytes];
	[self sendFunction:[[TDGetCallbackQueryAnswer alloc] initWithChatId:chatId messageId:messageId payload:payload]
		typedCompletion:^(TDCallbackQueryAnswer *answer, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotCallbackAnswer(answer), nil);
		}];
}

#pragma mark - bot profile and commands

- (NSArray *)tgb_commandGroups:(NSArray<TDBotCommands *> *)groups {
	NSMutableArray *out = [NSMutableArray array];
	for (TDBotCommands *group in groups) {
		NSArray *commands = TGBotCommandsFromList(group.commands);
		if (!group.botUserId || !commands.count)
			continue;
		[out addObject:@{
			@"botUserId" : @(group.botUserId),
			@"name" : ([self nameForUserId:group.botUserId] ?: TGStr_Attachment_Bot()),
			@"commands" : commands,
		}];
	}
	return out;
}

- (void)tgb_botCommandsForBasicGroupId:(int64_t)basicGroupId
							completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetBasicGroupFullInfo alloc] initWithBasicGroupId:basicGroupId]
		typedCompletion:^(TDBasicGroupFullInfo *full, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([self tgb_commandGroups:full.botCommands], nil);
		}];
}

- (void)tgb_botCommandsForSupergroupId:(int64_t)supergroupId
							completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:supergroupId]
		typedCompletion:^(TDSupergroupFullInfo *full, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([self tgb_commandGroups:full.botCommands], nil);
		}];
}

- (void)botCommandsInGroup:(int64_t)chatId completion:(void (^)(NSArray *, TDError *))completion {
	NSDictionary *known = self.chatsById[@(chatId)];
	NSNumber *basicGroupId = known[@"basicGroupId"];
	NSNumber *supergroupId = known[@"supergroupId"];
	if (basicGroupId) {
		[self tgb_botCommandsForBasicGroupId:basicGroupId.longLongValue completion:completion];
		return;
	}
	if (supergroupId) {
		[self tgb_botCommandsForSupergroupId:supergroupId.longLongValue completion:completion];
		return;
	}
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TDChatType *type = chat.type;
			if (type && type.kind == TDChatTypeKindChatTypeBasicGroup) {
				[self tgb_botCommandsForBasicGroupId:((TDChatTypeBasicGroup *)type).basicGroupId completion:completion];
			} else if (type && type.kind == TDChatTypeKindChatTypeSupergroup) {
				[self tgb_botCommandsForSupergroupId:((TDChatTypeSupergroup *)type).supergroupId completion:completion];
			} else {
				completion(@[], nil);
			}
		}];
}

- (void)botInfoForUser:(int64_t)userId completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:userId]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotInfoFromFullInfo(full), nil);
		}];
}

- (void)botCommandsForUser:(int64_t)userId completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:userId]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotCommandsFromList(full.botInfo.commands), nil);
		}];
}

- (void)botCommandsForUser:(int64_t)userId
			matchingPrefix:(NSString *)prefix
				completion:(void (^)(NSArray *, TDError *))completion {
	NSString *needle = prefix ?: @"";
	if ([needle hasPrefix:@"/"])
		needle = [needle substringFromIndex:1];
	needle = [needle lowercaseString];

	[self botCommandsForUser:userId completion:^(NSArray *commands, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		if (needle.length == 0) {
			completion(commands, nil);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (NSDictionary *command in commands) {
			if ([[TGBString(command[@"command"]) lowercaseString] hasPrefix:needle])
				[out addObject:command];
		}
		completion(out, nil);
	}];
}

- (void)menuButtonForBot:(int64_t)userId completion:(void (^)(NSDictionary *, TDError *))completion {
	[self request:@{@"@type" : @"getMenuButton", @"user_id" : @(userId)}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(nil, TGBotsFailure(TGResultErrorMessage(result)));
				return;
			}
			completion(@{@"text" : TGBString(result[@"text"]),
				@"url" : TGBString(result[@"url"])}, nil);
		}];
}

#pragma mark - starting a bot

- (void)startBot:(int64_t)botUserId
		  inChat:(int64_t)chatId
	   parameter:(NSString *)parameter
	  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSendBotStartMessage alloc] initWithBotUserId:botUserId chatId:chatId parameter:parameter ?: @""]
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)botStartLinkInfo:(NSString *)link completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetInternalLinkType alloc] initWithLink:link ?: @""]
		typedCompletion:^(TDInternalLinkType *type, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotStartLinkInfo(type), nil);
		}];
}

- (void)chatsAcceptingBots:(BOOL)channelsOnly
				completion:(void (^)(NSArray *))completion {
	if (!completion)
		return;

	NSMutableArray *out = [NSMutableArray array];
	for (id key in self.chatsById) {
		NSDictionary *chat = TGBDict(self.chatsById[key]);
		NSDictionary *type = TGBDict(chat[@"type"]);
		NSString *kind = TGBString(type[@"@type"]);
		BOOL supergroup = TDChatTypeKindForTypeName(kind) == TDChatTypeKindChatTypeSupergroup;
		BOOL channel = supergroup && [TGBNumber(type[@"is_channel"]) boolValue];
		BOOL basicGroup = TDChatTypeKindForTypeName(kind) == TDChatTypeKindChatTypeBasicGroup;
		if (channelsOnly ? !channel : !(basicGroup || (supergroup && !channel)))
			continue;
		int64_t chatId = [TGBNumber(chat[@"id"]) longLongValue];
		if (chatId == 0)
			continue;
		[out addObject:@{@"chatId" : @(chatId), @"title" : TGBString(chat[@"title"])}];
	}
	[out sortUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
		return [left[@"title"] localizedCaseInsensitiveCompare:right[@"title"]];
	}];
	completion([out copy]);
}

- (void)addBot:(int64_t)botUserId
			toChat:(int64_t)chatId
	administratorRights:(NSDictionary *)rights
		 parameter:(NSString *)parameter
		completion:(void (^)(int64_t, TDError *))completion {
	if (botUserId == 0 || chatId == 0) {
		if (completion)
			completion(0, TGBotsFailure(@"notFound"));
		return;
	}

	BOOL wantsRights = TGBotAdminRightsRequested(rights);
	NSString *startParameter = parameter ?: @"";

	void (^start)(int64_t) = ^(int64_t targetChatId) {
		[self startBot:botUserId inChat:targetChatId parameter:startParameter
			completion:^(TDError *error) {
				if (!completion)
					return;
				if (error) {
					completion(0, error);
					return;
				}
				completion(targetChatId, nil);
			}];
	};

	void (^promote)(int64_t) = ^(int64_t targetChatId) {
		TDChatMemberStatusAdministrator *status = [[TDChatMemberStatusAdministrator alloc] initWithCanBeEdited:NO
																										rights:TGBotAdminRightsRequest(rights)];
		[self sendFunction:[[TDSetChatMemberStatus alloc] initWithChatId:targetChatId
																memberId:[[TDMessageSenderUser alloc] initWithUserId:botUserId]
																  status:status]
			typedCompletion:^(TDOk *result, TDError *error) {
				if (error) {
					if (completion)
						completion(0, error);
					return;
				}
				start(targetChatId);
			}];
	};

	if (!wantsRights) {
		[self sendFunction:[[TDAddChatMember alloc] initWithChatId:chatId userId:botUserId forwardLimit:0]
			typedCompletion:^(TDOk *result, TDError *error) {
				if (error) {
					if (completion)
						completion(0, error);
					return;
				}
				start(chatId);
			}];
		return;
	}

	NSString *chatKind = TGBString(TGBDict(TGBDict(self.chatsById[@(chatId)])[@"type"])[@"@type"]);
	if (TDChatTypeKindForTypeName(chatKind) != TDChatTypeKindChatTypeBasicGroup) {
		promote(chatId);
		return;
	}

	[self sendFunction:[[TDUpgradeBasicGroupChatToSupergroupChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *upgraded, TDError *error) {
			if (error) {
				if (completion)
					completion(0, error);
				return;
			}
			promote(upgraded.identifier);
		}];
}

- (void)openBotStartLink:(NSString *)link completion:(void (^)(int64_t, TDError *))completion {
	if (!link.length)
		return;
	if (!TGBotStartLinksInFlight)
		TGBotStartLinksInFlight = [NSMutableSet set];
	if ([TGBotStartLinksInFlight containsObject:link])
		return;
	[TGBotStartLinksInFlight addObject:link];

	void (^finish)(int64_t, TDError *) = ^(int64_t openedChatId, TDError *error) {
		[TGBotStartLinksInFlight removeObject:link];
		if (completion)
			completion(openedChatId, error);
	};

	[self botStartLinkInfo:link completion:^(NSDictionary *info, TDError *error) {
		if (error) {
			finish(0, error);
			return;
		}
		if (!info) {
			finish(0, TGBotsFailure(@"notFound"));
			return;
		}
		if ([info[@"inGroup"] boolValue] || [info[@"inChannel"] boolValue]) {
			finish(0, TGBotsFailure(@"pickChat"));
			return;
		}
		NSString *parameter = TGBString(info[@"parameter"]);
		[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:TGBString(info[@"username"])]
			typedCompletion:^(TDChat *chat, TDError *searchError) {
				if (searchError) {
					finish(0, TGBotsFailure(@"notFound"));
					return;
				}
				int64_t chatId = chat.identifier;
				int64_t botUserId = TGBotPrivateUserId(chat);
				if (chatId == 0 || botUserId == 0) {
					finish(0, TGBotsFailure(@"notFound"));
					return;
				}
				[self startBot:botUserId inChat:chatId parameter:parameter
					completion:^(TDError *startError) {
						if (startError) {
							finish(0, startError);
							return;
						}
						finish(chatId, nil);
					}];
			}];
	}];
}

- (void)resetBotStartLinksForAccountSwitch {
	[TGBotStartLinksInFlight removeAllObjects];
}

#pragma mark - write access

- (void)canBotSendMessages:(int64_t)botUserId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCanBotSendMessages alloc] initWithBotUserId:botUserId]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)allowBotToSendMessages:(int64_t)botUserId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDAllowBotToSendMessages alloc] initWithBotUserId:botUserId]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - inline queries

- (void)inlineQueryToBot:(int64_t)botUserId
				  inChat:(int64_t)chatId
				   query:(NSString *)query
				  offset:(NSString *)offset
			  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetInlineQueryResults alloc] initWithBotUserId:botUserId
																   chatId:chatId
															 userLocation:nil
																	query:query ?: @""
																   offset:offset ?: @""]
		typedCompletion:^(TDInlineQueryResults *results, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotInlineQueryResults(results), nil);
		}];
}

- (void)sendInlineResult:(NSString *)resultId
				 queryId:(NSNumber *)queryId
				  toChat:(int64_t)chatId
				  thread:(int64_t)threadId
	 directMessagesTopic:(int64_t)directMessagesTopicId
			  savedTopic:(int64_t)savedTopicId
				 replyTo:(int64_t)replyToId
				 hideVia:(BOOL)hideVia {
	NSMutableDictionary *request = [@{
		@"@type" : @"sendInlineQueryResultMessage",
		@"chat_id" : @(chatId),
		@"query_id" : queryId ?: @0,
		@"result_id" : resultId ?: @"",
		@"hide_via_bot" : hideVia ? @YES : @NO,
	} mutableCopy];

	NSDictionary *topic = TGSendTopicDictionary(threadId, directMessagesTopicId, savedTopicId,
		TGBotsChatIsForum(self, chatId));
	if (topic)
		request[@"topic_id"] = topic;

	NSDictionary *replyTo = TGReplyToDictionary(replyToId, nil, nil, 0);
	if (replyTo)
		request[@"reply_to"] = replyTo;

	[self send:request];
}

#pragma mark - users

- (void)tgb_usersForIds:(NSArray<NSNumber *> *)userIds completion:(void (^)(NSArray *, TDError *))completion {
	NSArray *ids = userIds ?: @[];
	if (ids.count == 0) {
		if (completion)
			completion(@[], nil);
		return;
	}

	NSMutableArray *out = [NSMutableArray array];
	for (NSInteger i = 0; i < ids.count; i++)
		[out addObject:[NSNull null]];

	__block NSUInteger remaining = ids.count;
	__block TDError *firstError = nil;
	for (NSInteger i = 0; i < ids.count; i++) {
		NSInteger index = i;
		[self sendFunction:[[TDGetUser alloc] initWithUserId:[ids[i] longLongValue]]
			typedCompletion:^(TDUser *user, TDError *error) {
				if (error && !firstError)
					firstError = error;
				if (!error)
					out[index] = TGBotUserSummary(user);
				if (--remaining > 0)
					return;
				if (!completion)
					return;
				if (firstError) {
					completion(nil, firstError);
					return;
				}
				completion([out copy], nil);
			}];
	}
}

- (void)recentInlineBotsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetRecentInlineBots alloc] init]
		typedCompletion:^(TDUsers *users, TDError *error) {
			if (error) {
				if (completion)
					completion(nil, error);
				return;
			}
			[self tgb_usersForIds:users.userIds completion:^(NSArray *bots, TDError *usersError) {
				if (completion)
					completion(bots, usersError);
			}];
		}];
}

- (void)similarBotsFor:(int64_t)botUserId
			completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetBotSimilarBots alloc] initWithBotUserId:botUserId]
		typedCompletion:^(TDUsers *users, TDError *error) {
			if (error) {
				if (completion)
					completion(nil, 0, error);
				return;
			}
			[self tgb_usersForIds:users.userIds completion:^(NSArray *bots, TDError *usersError) {
				if (completion)
					completion(bots, users.totalCount, usersError);
			}];
		}];
}

- (void)openSimilarBot:(int64_t)openedBotUserId fromBot:(int64_t)botUserId {
	[self sendFunction:[[TDOpenBotSimilarBot alloc] initWithBotUserId:botUserId openedBotUserId:openedBotUserId]
		typedCompletion:nil];
}

#pragma mark - message decoration

- (void)viaBotForMessage:(NSDictionary *)message completion:(void (^)(NSString *, TDError *))completion {
	NSDictionary *m = TGBDict(message);
	NSNumber *botId = [m[@"via_bot_user_id"] isKindOfClass:NSNumber.class]
		? m[@"via_bot_user_id"]
		: m[@"viaBotId"];
	if (![botId isKindOfClass:NSNumber.class] || [botId longLongValue] == 0) {
		if (completion)
			completion(nil, nil);
		return;
	}

	[self sendFunction:[[TDGetUser alloc] initWithUserId:[botId longLongValue]]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSString *username = TGBotUsername(user);
			completion(username.length > 0 ? username : nil, nil);
		}];
}

- (NSString *)botServiceTextForMessage:(NSDictionary *)message {
	NSDictionary *m = TGBDict(message);
	NSDictionary *content = TGBDict(m[@"content"]) ?: m;
	NSString *type = TGBString(content[@"@type"]);

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageBotWriteAccessAllowed) {
		NSString *reason = TGBString(TGBDict(content[@"reason"])[@"@type"]);
		if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp) {
			NSString *appTitle = TGBString(TGBDict(TGBDict(content[@"reason"])[@"web_app"])[@"title"]);
			return TGStr_AuthSessions_MessageApp(appTitle);
		}
		return TGStr_Notification_BotWriteAllowedRequest();
	}

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageUsersShared) {
		NSString *botName = TGBString(TGBDict(self.chatsById[m[@"chat_id"]])[@"title"]);
		NSMutableArray *names = [NSMutableArray array];
		for (NSDictionary *rawUser in TGBArray(content[@"users"])) {
			NSDictionary *user = TGBDict(rawUser);
			NSString *full = [[NSString stringWithFormat:@"%@ %@",
				TGBString(user[@"first_name"]), TGBString(user[@"last_name"])]
				stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
			if (full.length)
				[names addObject:full];
		}
		NSString *joined = [names componentsJoinedByString:@", "];
		if (names.count == 1)
			return TGStr_Notification_RequestedPeer(joined, botName);
		return TGStr_Notification_RequestedPeerMultiple(joined, botName);
	}

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatShared) {
		NSString *botName = TGBString(TGBDict(self.chatsById[m[@"chat_id"]])[@"title"]);
		NSString *sharedChatTitle = TGBString(TGBDict(content[@"chat"])[@"title"]);
		return TGStr_Notification_RequestedPeer(sharedChatTitle, botName);
	}

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageWebAppDataSent ||
		TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageWebAppDataReceived) {
		NSString *buttonText = TGBString(content[@"button_text"]);
		return TGStr_Notification_WebAppSentData(buttonText);
	}

	return nil;
}

#pragma mark - verification granting

- (void)botVerificationParametersForBotUserId:(int64_t)botUserId
								   completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!completion)
		return;
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:botUserId]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGBotVerificationParameters(full.botInfo.verificationParameters), nil);
		}];
}

- (void)resolveBotVerificationTargetForUsername:(NSString *)username
									 completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!completion)
		return;
	NSString *name = username ?: @"";
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		completion(nil, TGBotsFailure(@"notFound"));
		return;
	}
	[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:name]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *target = TGBotVerificationTarget(chat);
			if (!target) {
				completion(nil, TGBotsFailure(@"notFound"));
				return;
			}
			completion(target, nil);
		}];
}

- (void)grantBotVerification:(int64_t)botUserId
				  toTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
		   customDescription:(NSString *)customDescription
				  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetMessageSenderBotVerification alloc] initWithBotUserId:botUserId
																	   verifiedId:TGBotVerifiedSender(targetId, targetIsChat)
															   customDescription:customDescription ?: @""]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)revokeBotVerification:(int64_t)botUserId
				fromTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
				   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRemoveMessageSenderBotVerification alloc] initWithBotUserId:botUserId
																		  verifiedId:TGBotVerifiedSender(targetId, targetIsChat)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

@end
