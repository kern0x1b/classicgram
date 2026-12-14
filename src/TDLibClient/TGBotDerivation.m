#import "TGBotDerivation.h"
#import "TDLib.h"

NSArray *TGBotCommandsFromList(NSArray<TDBotCommand *> *commands) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDBotCommand *command in commands) {
		[out addObject:@{
			@"command" : command.command,
			@"description" : command.descriptionValue,
			@"isEphemeral" : @(command.isEphemeral),
		}];
	}
	return out;
}

BOOL TGBotAdminRightsRequested(TDChatAdministratorRights *rights) {
	return rights.canManageChat || rights.canChangeInfo || rights.canPostMessages || rights.canEditMessages
		|| rights.canDeleteMessages || rights.canInviteUsers || rights.canRestrictMembers || rights.canPinMessages
		|| rights.canManageTopics || rights.canPromoteMembers || rights.canManageVideoChats || rights.canPostStories
		|| rights.canEditStories || rights.canDeleteStories || rights.canManageDirectMessages || rights.canManageTags
		|| rights.isAnonymous;
}

TDChatAdministratorRights *TGBotAdminRightsRequest(TDChatAdministratorRights *rights) {
	if (!rights)
		return nil;
	return [[TDChatAdministratorRights alloc] initWithCanManageChat:rights.canManageChat
		canChangeInfo:rights.canChangeInfo
		canPostMessages:rights.canPostMessages
		canEditMessages:rights.canEditMessages
		canDeleteMessages:rights.canDeleteMessages
		canInviteUsers:rights.canInviteUsers
		canRestrictMembers:rights.canRestrictMembers
		canPinMessages:rights.canPinMessages
		canManageTopics:rights.canManageTopics
		canPromoteMembers:rights.canPromoteMembers
		canManageVideoChats:rights.canManageVideoChats
		canPostStories:rights.canPostStories
		canEditStories:rights.canEditStories
		canDeleteStories:rights.canDeleteStories
		canManageDirectMessages:rights.canManageDirectMessages
		canManageTags:rights.canManageTags
		canSendWelcomeMessages:NO
		isAnonymous:rights.isAnonymous];
}

NSDictionary *TGBotUserSummary(TDUser *user) {
	NSString *full = [NSString stringWithFormat:@"%@ %@", user.firstName, user.lastName];
	NSMutableDictionary *summary = [@{
		@"id" : @(user.identifier),
		@"name" : [full stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]],
	} mutableCopy];
	NSString *username = TGBotUsername(user);
	if (username)
		summary[@"username"] = username;
	return [summary copy];
}

NSString *TGBotUsername(TDUser *user) {
	return user.usernames.activeUsernames.firstObject;
}

TDMessageSender *TGBotVerifiedSender(int64_t targetId, BOOL isChat) {
	if (isChat)
		return [[TDMessageSenderChat alloc] initWithChatId:targetId];
	return [[TDMessageSenderUser alloc] initWithUserId:targetId];
}

int64_t TGBotPrivateUserId(TDChat *chat) {
	TDChatType *type = chat.type;
	if (!type || type.kind != TDChatTypeKindChatTypePrivate)
		return 0;
	return ((TDChatTypePrivate *)type).userId;
}

int64_t TGBotVerificationTargetId(TDChat *chat) {
	TDChatType *type = chat.type;
	if (!type)
		return 0;
	switch (type.kind) {
		case TDChatTypeKindChatTypePrivate:
			return ((TDChatTypePrivate *)type).userId;
		case TDChatTypeKindChatTypeSupergroup:
		case TDChatTypeKindChatTypeBasicGroup:
			return chat.identifier;
		case TDChatTypeKindChatTypeSecret:
		case TDChatTypeKindUnknown:
			return 0;
	}
}

BOOL TGBotVerificationTargetIsChat(TDChat *chat) {
	TDChatType *type = chat.type;
	if (!type)
		return NO;
	switch (type.kind) {
		case TDChatTypeKindChatTypeSupergroup:
		case TDChatTypeKindChatTypeBasicGroup:
			return YES;
		case TDChatTypeKindChatTypePrivate:
		case TDChatTypeKindChatTypeSecret:
		case TDChatTypeKindUnknown:
			return NO;
	}
}

TDError *TGBotsFailure(NSString *reason) {
	return [[TDError alloc] initWithCode:400 message:reason];
}
