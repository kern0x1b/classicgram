#import "TGBotDerivation.h"
#import "TGBotAdminRights.h"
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

NSDictionary *TGBotAdminRightsDictionary(TDChatAdministratorRights *rights) {
	if (!rights)
		return nil;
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
	if (!rights)
		return nil;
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
