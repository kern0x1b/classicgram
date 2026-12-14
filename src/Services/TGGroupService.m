#import "TDLib.h"
#import "TGChatService.h"
#import "TGGroupService.h"

static TDError *TGGroupsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

@implementation TGGroupService

+ (void)supergroupIdForChatId:(int64_t)chatId completion:(void (^)(int64_t supergroupId, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(0, error);
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(0, [[TDError alloc] initWithCode:400 message:@"CHAT_NOT_SUPERGROUP"]);
			return;
		}
		completion(((TDChatTypeSupergroup *)chat.type).supergroupId, nil);
	}];
}

+ (void)setUsername:(NSString *)username forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self setUsernameWithSupergroupId:supergroupId username:username completion:completion];
	}];
}

+ (void)setUsername:(NSString *)username active:(BOOL)active forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self toggleUsernameIsActiveWithSupergroupId:supergroupId username:username isActive:active completion:completion];
	}];
}

+ (void)reorderUsernames:(NSArray<NSString *> *)usernames forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self reorderActiveUsernamesWithSupergroupId:supergroupId usernames:usernames completion:completion];
	}];
}

+ (void)groupInfoForChatId:(int64_t)chatId completion:(void (^)(TDChat *chat, TDBasicGroup *basicGroup, TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, nil, nil, nil, nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
			[self basicGroupFullInfoWithBasicGroupId:basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil, nil, nil, nil, nil, fullError);
					return;
				}
				[self basicGroupWithBasicGroupId:basicGroupId completion:^(TDBasicGroup *group, TDError *groupError) {
					if (groupError) {
						completion(nil, nil, nil, nil, nil, groupError);
						return;
					}
					completion(chat, group, full, nil, nil, nil);
				}];
			}];
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, nil, nil, nil, nil, TGGroupsFailure(@"Chat is not a group"));
			return;
		}
		int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
		[self supergroupWithSupergroupId:supergroupId completion:^(TDSupergroup *group, TDError *groupError) {
			if (groupError) {
				completion(nil, nil, nil, nil, nil, groupError);
				return;
			}
			[self supergroupFullInfoWithSupergroupId:supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil, nil, nil, nil, nil, fullError);
					return;
				}
				completion(chat, nil, nil, group, full, nil);
			}];
		}];
	}];
}

+ (void)defaultPermissionsInGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *permissions, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (!chat.permissions) {
			completion(nil, TGGroupsFailure(@"Chat has no default permissions"));
			return;
		}
		completion(chat.permissions, nil);
	}];
}

+ (void)primaryInviteLinkForGroup:(int64_t)chatId completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[self inviteLinkOfFullInfoForChat:chatId completion:^(TDChatInviteLink *existing, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (existing.inviteLink.length) {
			completion(existing, nil);
			return;
		}
		[self replacePrimaryInviteLinkForGroup:chatId completion:completion];
	}];
}

+ (void)inviteLinkOfFullInfoForChat:(int64_t)chatId completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
			[self basicGroupFullInfoWithBasicGroupId:basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil, fullError);
					return;
				}
				completion(full.inviteLink, nil);
			}];
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, TGGroupsFailure(@"Chat is not a group"));
			return;
		}
		int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
		[self supergroupFullInfoWithSupergroupId:supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
			if (fullError) {
				completion(nil, fullError);
				return;
			}
			completion(full.inviteLink, nil);
		}];
	}];
}

+ (void)memberOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatMember *member, TDError *error))completion {
	[self chatMemberWithChatId:chatId memberId:[[TDMessageSenderUser alloc] initWithUserId:userId] completion:completion];
}

+ (void)myMemberInGroup:(int64_t)chatId completion:(void (^)(TDChatMember *member, TDError *error))completion {
	[self meWithCompletion:^(TDUser *user, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (!user.identifier) {
			completion(nil, TGGroupsFailure(@"Current user is unknown"));
			return;
		}
		[self memberOfUser:user.identifier inGroup:chatId completion:completion];
	}];
}

+ (void)dismissAdministratorWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *error))completion {
	[self setMemberStatusWithChatId:chatId
						   memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
							 status:[[TDChatMemberStatusMember alloc] initWithMemberUntilDate:0]
						 completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setMemberRestrictedWithChatId:(int64_t)chatId userId:(int64_t)userId permissions:(TDChatPermissions *)permissions completion:(void (^)(TDError *error))completion {
	[self setMemberStatusWithChatId:chatId
						   memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
							 status:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES restrictedUntilDate:0 permissions:permissions]
						 completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setMemberLeftWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *error))completion {
	[self setMemberStatusWithChatId:chatId
						   memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
							 status:[[TDChatMemberStatusLeft alloc] init]
						 completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)deleteMessagesFromMemberWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *error))completion {
	[self deleteMessagesBySenderWithChatId:chatId
								  senderId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)permissionsOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *permissions, BOOL isRestricted, NSInteger untilDate, TDError *error))completion {
	[self memberOfUser:userId inGroup:chatId completion:^(TDChatMember *member, TDError *error) {
		if (error) {
			completion(nil, NO, 0, error);
			return;
		}
		TDChatMemberStatus *status = member.status;
		if (status.kind == TDChatMemberStatusKindChatMemberStatusRestricted) {
			TDChatMemberStatusRestricted *restricted = (TDChatMemberStatusRestricted *)status;
			completion(restricted.permissions, YES, restricted.restrictedUntilDate, nil);
			return;
		}
		if (status.kind == TDChatMemberStatusKindChatMemberStatusBanned) {
			completion(nil, YES, ((TDChatMemberStatusBanned *)status).bannedUntilDate, nil);
			return;
		}
		[self defaultPermissionsInGroup:chatId completion:^(TDChatPermissions *permissions, TDError *defaultError) {
			if (defaultError) {
				completion(nil, NO, 0, defaultError);
				return;
			}
			completion(permissions, NO, 0, nil);
		}];
	}];
}

@end
