#import "TDError.h"
#import "TDOk.h"
#import "TGBase64.h"
#import "TGClient+ChatState.h"
#import "TGStringTruncation.h"
#import "TGClient+Private.h"
#import "TGClient+Groups.h"
#import "TGClient+ChatList.h"
#import "TGClient+TypedAnswer.h"
#import "TGFlattenGroups.h"
#import "TGGroupsDerivation.h"
#import "TDBasicGroup.h"
#import "TDBasicGroupFullInfo.h"
#import "TDCanTransferOwnership.h"
#import "TDCanTransferOwnershipResult.h"
#import "TDChat.h"
#import "TDChatAdministrator.h"
#import "TDChatAdministrators.h"
#import "TDChatAdministratorRights.h"
#import "TDChatInviteLink.h"
#import "TDChatInviteLinkCount.h"
#import "TDChatInviteLinkCounts.h"
#import "TDChatInviteLinkMember.h"
#import "TDChatInviteLinkMembers.h"
#import "TDChatMember.h"
#import "TDChatMembers.h"
#import "TDChatMemberStatus.h"
#import "TDChatMemberStatusAdministrator.h"
#import "TDChatMemberStatusBanned.h"
#import "TDChatMemberStatusCreator.h"
#import "TDChatMemberStatusLeft.h"
#import "TDChatMemberStatusMember.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDChatMembersFilter.h"
#import "TDChatPermissions.h"
#import "TDChatType.h"
#import "TDChatTypeBasicGroup.h"
#import "TDChatTypeSupergroup.h"
#import "TDChats.h"
#import "TDCheckChatUsername.h"
#import "TDCheckChatUsernameResult.h"
#import "TDCreateNewBasicGroupChat.h"
#import "TDCreateNewSupergroupChat.h"
#import "TDCreatedBasicGroupChat.h"
#import "TDFailedToAddMember.h"
#import "TDFailedToAddMembers.h"
#import "TDGetBasicGroup.h"
#import "TDGetBasicGroupFullInfo.h"
#import "TDGetChat.h"
#import "TDGetChatAdministrators.h"
#import "TDGetChatInviteLinkCounts.h"
#import "TDGetChatInviteLinkMembers.h"
#import "TDGetChatMember.h"
#import "TDGetChatOwnerAfterLeaving.h"
#import "TDGetCreatedPublicChats.h"
#import "TDGetMe.h"
#import "TDGetSupergroup.h"
#import "TDGetSupergroupFullInfo.h"
#import "TDGetSupergroupMembers.h"
#import "TDGetUser.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDPublicChatType.h"
#import "TDPublicChatTypeHasUsername.h"
#import "TDProfileTab.h"
#import "TDReportChat.h"
#import "TDSetChatTitle.h"
#import "TDSetChatDescription.h"
#import "TDSetChatPhoto.h"
#import "TDInputChatPhotoStatic.h"
#import "TDInputFileLocal.h"
#import "TDReportChatResult.h"
#import "TDReportSupergroupSpam.h"
#import "TDRestrictionInfo.h"
#import "TDSearchChatMembers.h"
#import "TDSearchStickerSet.h"
#import "TDSetChatMemberStatus.h"
#import "TDSetChatMemberTag.h"
#import "TDSetChatPermissions.h"
#import "TDSetSupergroupMainProfileTab.h"
#import "TDSetSupergroupStickerSet.h"
#import "TDSetSupergroupUnrestrictBoostCount.h"
#import "TDSetSupergroupUsername.h"
#import "TDStickerSet.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDSupergroupMembersFilter.h"
#import "TDToggleSupergroupHasAggressiveAntiSpamEnabled.h"
#import "TDToggleSupergroupHasAutomaticTranslation.h"
#import "TDToggleSupergroupHasHiddenMembers.h"
#import "TDToggleSupergroupIsAllHistoryAvailable.h"
#import "TDToggleSupergroupIsBroadcastGroup.h"
#import "TDToggleSupergroupIsForum.h"
#import "TDToggleSupergroupJoinByRequest.h"
#import "TDToggleSupergroupJoinToSendMessages.h"
#import "TDToggleSupergroupSignMessages.h"
#import "TDToggleSupergroupUsernameIsActive.h"
#import "TDReorderSupergroupActiveUsernames.h"
#import "TDUpgradeBasicGroupChatToSupergroupChat.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TDVideoChat.h"
#import "TDChatInviteLinkMember.h"
#import "TDProcessChatJoinRequest.h"
#import "TDBanChatMember.h"
#import "TDDeleteChatMessagesBySender.h"
#import "TDAddChatMember.h"
#import "TDAddChatMembers.h"
#import "TDTransferChatOwnership.h"
#import "TDEditChatInviteLink.h"
#import "TDRevokeChatInviteLink.h"
#import "TDReplacePrimaryChatInviteLink.h"
#import "TDChatInviteLink.h"
#import "TDSetChatPermissions.h"
#import "TDSetChatMemberTag.h"
#import "TDCanTransferOwnership.h"
#import "TDTransferChatOwnership.h"

static TDError *TGGroupsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static NSDictionary *TGDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

@interface TGClient (GroupsPrivate)
- (NSDictionary *)grp_flattenMember:(TDChatMember *)member;
- (NSArray *)grp_flattenMembers:(NSArray<TDChatMember *> *)members;
- (void)grp_run:(TDFunction *)function completion:(void (^ _Nullable)(TDError *error))completion;
- (void)grp_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion;
- (void)grp_supergroupOfChat:(int64_t)chatId
				  completion:(void (^)(int64_t supergroupId, TDError *error))completion;
- (void)grp_withSupergroup:(int64_t)chatId
				  function:(TDFunction *(^)(int64_t supergroupId))function
				completion:(void (^ _Nullable)(TDError *error))completion;
- (void)grp_setStatus:(TDChatMemberStatus *)status
			   ofUser:(int64_t)userId
			  inGroup:(int64_t)chatId
		   completion:(void (^ _Nullable)(TDError *error))completion;
- (void)grp_link:(TDFunction *)function completion:(void (^ _Nullable)(NSDictionary *link, TDError *error))completion;
@end

@implementation TGClient (Groups)

#pragma mark - shared plumbing

- (NSDictionary *)grp_flattenMember:(TDChatMember *)member {
	NSDictionary *identity = TGFlattenMemberIdentity(member.memberId.rawJSON);
	BOOL isChat = [identity[@"isChat"] boolValue];
	int64_t userId = [identity[@"userId"] longLongValue];
	int64_t chatId = [identity[@"chatId"] longLongValue];
	TDChatMemberStatus *status = member.status;
	NSString *name = TGStatusName(status.typeName);

	NSInteger untilDate = 0;
	NSDictionary *rights = nil;
	NSDictionary *permissions = nil;
	BOOL canBeEdited = NO;
	if (status.kind == TDChatMemberStatusKindChatMemberStatusRestricted) {
		TDChatMemberStatusRestricted *restricted = (TDChatMemberStatusRestricted *)status;
		untilDate = restricted.restrictedUntilDate;
		permissions = restricted.permissions.rawJSON;
	} else if (status.kind == TDChatMemberStatusKindChatMemberStatusBanned) {
		untilDate = ((TDChatMemberStatusBanned *)status).bannedUntilDate;
	} else if (status.kind == TDChatMemberStatusKindChatMemberStatusMember) {
		untilDate = ((TDChatMemberStatusMember *)status).memberUntilDate;
	} else if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator) {
		TDChatMemberStatusAdministrator *administrator = (TDChatMemberStatusAdministrator *)status;
		canBeEdited = administrator.canBeEdited;
		rights = administrator.rights.rawJSON;
	}

	NSDictionary *userRecord = isChat ? nil : TGDict(self.userRecordsById[@(userId)]);
	NSDictionary *presence = userRecord ? TGUserStatusInfo(TGDict(userRecord[@"status"])) : nil;
	NSString *displayName = isChat ? ([self cachedTitleForChatId:chatId] ?: @"")
									: ([self nameForUserId:userId] ?: @"");
	return @{
		@"id" : @(isChat ? chatId : userId),
		@"isChat" : @(isChat),
		@"name" : displayName,
		@"status" : name,
		@"customTitle" : TGString(member.tag),
		@"isOwner" : @([name isEqualToString:@"creator"]),
		@"isAdmin" : @([name isEqualToString:@"creator"] ||
			[name isEqualToString:@"administrator"]),
		@"untilDate" : @(untilDate),
		@"inviterUserId" : @(member.inviterUserId),
		@"joinedDate" : @(member.joinedChatDate),
		@"canBeEdited" : @(canBeEdited),
		@"rights" : rights ? TGReadFlags(rights, TGAdminRightKeys()) : @{},
		@"permissions" : permissions ? TGReadFlags(permissions, TGPermissionKeys()) : @{},
		@"presenceText" : TGString(presence[@"text"]),
		@"presenceIsOnline" : @([presence[@"isOnline"] boolValue]),
	};
}

- (NSArray *)grp_flattenMembers:(NSArray<TDChatMember *> *)members {
	NSMutableArray *out = [NSMutableArray array];
	for (TDChatMember *member in members) {
		NSDictionary *flat = [self grp_flattenMember:member];
		if ([flat[@"id"] longLongValue])
			[out addObject:flat];
	}
	return out;
}

- (void)grp_run:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)grp_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(chat, error);
	}];
}

- (void)grp_supergroupOfChat:(int64_t)chatId
				  completion:(void (^)(int64_t supergroupId, TDError *error))completion {
	[self grp_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(0, error);
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			if (completion)
				completion(0, TGGroupsFailure(@"Chat is not a supergroup"));
			return;
		}
		if (completion)
			completion(((TDChatTypeSupergroup *)chat.type).supergroupId, nil);
	}];
}

- (void)grp_withSupergroup:(int64_t)chatId
				  function:(TDFunction *(^)(int64_t supergroupId))function
				completion:(void (^)(TDError *error))completion {
	[self grp_supergroupOfChat:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[self grp_run:function(supergroupId) completion:completion];
	}];
}

- (void)grp_setStatus:(TDChatMemberStatus *)status
			   ofUser:(int64_t)userId
			  inGroup:(int64_t)chatId
		   completion:(void (^)(TDError *error))completion {
	[self grp_run:[[TDSetChatMemberStatus alloc] initWithChatId:chatId
		memberId:[[TDMessageSenderUser alloc] initWithUserId:userId] status:status] completion:completion];
}

- (void)grp_link:(TDFunction *)function completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDChatInviteLink *link, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		NSDictionary *flat = TGFlattenInviteLink(link.rawJSON);
		if (!flat) {
			completion(nil, TGGroupsFailure(@"Invite link is missing"));
			return;
		}
		completion(flat, nil);
	}];
}

#pragma mark - creating groups

- (void)createBasicGroupWithTitle:(NSString *)title
						  userIds:(NSArray *)userIds
					   completion:(void (^)(int64_t, NSArray *, TDError *))completion {
	[self sendFunction:[[TDCreateNewBasicGroupChat alloc] initWithUserIds:userIds ?: @[]
		title:title ?: @"" messageAutoDeleteTime:0]
		typedCompletion:^(TDCreatedBasicGroupChat *created, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, @[], error);
				return;
			}
			NSMutableArray *failed = [NSMutableArray array];
			for (TDFailedToAddMember *entry in created.failedToAddMembers.failedToAddMembers)
				[failed addObject:@(entry.userId)];
			completion(created.chatId, failed, nil);
		}];
}

- (void)createSupergroupWithTitle:(NSString *)title
					  description:(NSString *)description
						isChannel:(BOOL)isChannel
						  isForum:(BOOL)isForum
					   completion:(void (^)(int64_t, TDError *))completion {
	[self sendFunction:[[TDCreateNewSupergroupChat alloc] initWithTitle:title ?: @"" isForum:isForum
		isChannel:isChannel descriptionValue:description ?: @"" location:nil messageAutoDeleteTime:0 forImport:NO]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (completion)
				completion(chat.identifier, error);
		}];
}

- (void)upgradeBasicGroupToSupergroup:(int64_t)chatId
						   completion:(void (^)(int64_t, TDError *))completion {
	[self sendFunction:[[TDUpgradeBasicGroupChatToSupergroupChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (completion)
				completion(chat.identifier, error);
		}];
}

#pragma mark - group info

- (void)groupInfoForChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[self grp_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
			[self sendFunction:[[TDGetBasicGroupFullInfo alloc] initWithBasicGroupId:basicGroupId]
				typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						if (completion)
							completion(nil, fullError);
						return;
					}
					[self sendFunction:[[TDGetBasicGroup alloc] initWithBasicGroupId:basicGroupId]
						typedCompletion:^(TDBasicGroup *group, TDError *groupError) {
							if (!completion)
								return;
							if (groupError) {
								completion(nil, groupError);
								return;
							}
							completion(TGGroupsBasicGroupInfo(chatId, chat, full, group), nil);
						}];
				}];
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			if (completion)
				completion(nil, TGGroupsFailure(@"Chat is not a group"));
			return;
		}
		int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
		[self sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:supergroupId]
			typedCompletion:^(TDSupergroup *group, TDError *groupError) {
				if (groupError) {
					if (completion)
						completion(nil, groupError);
					return;
				}
				[self sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:supergroupId]
					typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
						if (!completion)
							return;
						if (fullError) {
							completion(nil, fullError);
							return;
						}
						completion(TGGroupsSupergroupInfo(chatId, chat, group, full), nil);
					}];
			}];
	}];
}

- (void)setGroupChat:(int64_t)chatId title:(NSString *)title
		  completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDSetChatTitle alloc] initWithChatId:chatId title:title ?: @""] completion:completion];
}

- (void)setGroupChat:(int64_t)chatId description:(NSString *)description
		  completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDSetChatDescription alloc] initWithChatId:chatId descriptionValue:description ?: @""]
		completion:completion];
}

- (void)setGroupChat:(int64_t)chatId photoAtPath:(NSString *)path
		  completion:(void (^)(TDError *))completion {
	TDInputChatPhotoStatic *photo = nil;
	if (path.length)
		photo = [[TDInputChatPhotoStatic alloc] initWithPhoto:[[TDInputFileLocal alloc] initWithPath:path]];
	[self grp_run:[[TDSetChatPhoto alloc] initWithChatId:chatId photo:photo] completion:completion];
}

#pragma mark - members

- (void)membersInGroup:(int64_t)chatId
				filter:(NSString *)filter
				offset:(NSInteger)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *members, NSInteger totalCount, TDError *error))completion {
	NSInteger wanted = limit > 0 ? limit : 50;
	[self grp_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, 0, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
			[self sendFunction:[[TDGetSupergroupMembers alloc] initWithSupergroupId:supergroupId
				filter:[TDSupergroupMembersFilter objectWithJSON:TGSupergroupFilter(filter, nil)]
				offset:(int32_t)offset limit:(int32_t)wanted]
				typedCompletion:^(TDChatMembers *result, TDError *membersError) {
					if (!completion)
						return;
					if (membersError) {
						completion(nil, 0, membersError);
						return;
					}
					completion([self grp_flattenMembers:result.members], result.totalCount, nil);
				}];
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeBasicGroup) {
			if (completion)
				completion(nil, 0, TGGroupsFailure(@"Chat is not a group"));
			return;
		}
		int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
		[self sendFunction:[[TDGetBasicGroupFullInfo alloc] initWithBasicGroupId:basicGroupId]
			typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
				if (!completion)
					return;
				if (fullError) {
					completion(nil, 0, fullError);
					return;
				}
				NSArray *all = [self grp_flattenMembers:full.members];
				NSMutableArray *filtered = [NSMutableArray array];
				for (NSDictionary *member in all) {
					if ([filter isEqualToString:@"administrators"] &&
						![member[@"isAdmin"] boolValue])
						continue;
					if ([filter isEqualToString:@"banned"] ||
						[filter isEqualToString:@"restricted"])
						continue;
					[filtered addObject:member];
				}
				NSInteger total = (NSInteger)filtered.count;
				if (offset > 0 && offset < (NSInteger)filtered.count)
					filtered = [[filtered subarrayWithRange:
							NSMakeRange(offset, filtered.count - offset)] mutableCopy];
				else if (offset > 0)
					filtered = [NSMutableArray array];
				if ((NSInteger)filtered.count > wanted)
					filtered = [[filtered subarrayWithRange:NSMakeRange(0, wanted)] mutableCopy];
				completion(filtered, total, nil);
			}];
	}];
}

- (void)searchMembersInGroup:(int64_t)chatId
					   query:(NSString *)query
					  filter:(NSString *)filter
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *members, TDError *error))completion {
	[self sendFunction:[[TDSearchChatMembers alloc] initWithChatId:chatId query:query ?: @""
		limit:(int32_t)(limit > 0 ? limit : 50) filter:[TDChatMembersFilter objectWithJSON:TGChatMembersFilter(filter)]]
		typedCompletion:^(TDChatMembers *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([self grp_flattenMembers:result.members], nil);
		}];
}

- (void)mentionCandidatesInGroup:(int64_t)chatId
						   query:(NSString *)query
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *candidates, TDError *error))completion {
	NSInteger wanted = limit > 0 ? limit : 8;
	__block int64_t myUserId = 0;
	__block NSArray *rawMembers = nil;
	__block TDError *failure = nil;
	dispatch_group_t group = dispatch_group_create();

	dispatch_group_enter(group);
	[self sendFunction:[[TDGetMe alloc] init] typedCompletion:^(TDUser *me, TDError *error) {
		if (error)
			failure = failure ?: error;
		else
			myUserId = me.identifier;
		dispatch_group_leave(group);
	}];

	dispatch_group_enter(group);
	[self searchMembersInGroup:chatId query:(query ?: @"") filter:nil limit:wanted
					completion:^(NSArray *foundMembers, TDError *searchError) {
		if (searchError)
			failure = failure ?: searchError;
		rawMembers = foundMembers;
		dispatch_group_leave(group);
	}];

	dispatch_group_notify(group, dispatch_get_main_queue(), ^{
		if (!completion)
			return;
		if (failure) {
			completion(@[], failure);
			return;
		}
		NSMutableArray *members = [NSMutableArray arrayWithCapacity:rawMembers.count];
		for (NSDictionary *member in rawMembers) {
			if (myUserId && [member[@"id"] longLongValue] == myUserId)
				continue;
			[members addObject:member];
		}
		if (!members.count) {
			completion(@[], nil);
			return;
		}

		NSMutableArray *candidates = [NSMutableArray arrayWithCapacity:members.count];
		for (NSInteger i = 0; i < members.count; i++)
			[candidates addObject:[NSNull null]];

		__block NSUInteger left = members.count;
		void (^finish)(void) = ^{
			if (failure) {
				completion(@[], failure);
				return;
			}
			NSMutableArray *out = [NSMutableArray arrayWithCapacity:candidates.count];
			for (id value in candidates)
				if (![value isKindOfClass:NSNull.class])
					[out addObject:value];
			completion(out, nil);
		};

		[members enumerateObjectsUsingBlock:^(NSDictionary *member, NSUInteger idx, BOOL *stop) {
			int64_t userId = [member[@"id"] longLongValue];
			if (!userId) {
				if (--left == 0)
					finish();
				return;
			}
			NSDictionary *known = self.userRecordsById[@(userId)];
			if (known) {
				candidates[idx] = TGMentionCandidate(userId, TGActiveUsername(known),
					known[@"first_name"], known[@"last_name"], member[@"name"]);
				if (--left == 0)
					finish();
				return;
			}
			[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
				typedCompletion:^(TDUser *user, TDError *userError) {
					if (userError) {
						failure = failure ?: userError;
					} else {
						NSDictionary *json = user.rawJSON;
						[self capUserRegistriesIfNeeded];
						self.userRecordsById[@(userId)] = json;
						candidates[idx] = TGMentionCandidate(userId, TGActiveUsername(json),
							json[@"first_name"], json[@"last_name"], member[@"name"]);
					}
					if (--left == 0)
						finish();
				}];
		}];
	});
}

- (void)memberStatusOfUser:(int64_t)userId
				   inGroup:(int64_t)chatId
				completion:(void (^)(NSDictionary *member, TDError *error))completion {
	[self sendFunction:[[TDGetChatMember alloc] initWithChatId:chatId
		memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]]
		typedCompletion:^(TDChatMember *member, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([self grp_flattenMember:member], nil);
		}];
}

- (NSArray *)administratorRightKeys {
	return TGAdminRightKeys();
}

- (NSArray *)memberPermissionKeys {
	return TGPermissionKeys();
}

- (void)administratorRightsOfUser:(int64_t)userId
						  inGroup:(int64_t)chatId
					   completion:(void (^)(NSDictionary *, NSString *, BOOL, NSString *, TDError *))completion {
	[self sendFunction:[[TDGetChatMember alloc] initWithChatId:chatId
		memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]]
		typedCompletion:^(TDChatMember *member, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, NO, nil, error);
				return;
			}
			TDChatMemberStatus *status = member.status;
			NSArray *keys = TGAdminRightKeys();
			NSMutableDictionary *rights = [NSMutableDictionary dictionaryWithCapacity:keys.count];
			BOOL canBeEdited = NO;
			if (status.kind == TDChatMemberStatusKindChatMemberStatusCreator) {
				for (NSString *key in keys)
					rights[key] = @YES;
				rights[@"is_anonymous"] = @(((TDChatMemberStatusCreator *)status).isAnonymous);
			} else if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator) {
				TDChatMemberStatusAdministrator *administrator = (TDChatMemberStatusAdministrator *)status;
				canBeEdited = administrator.canBeEdited;
				NSDictionary *raw = administrator.rights.rawJSON ?: @{};
				for (NSString *key in keys)
					rights[key] = @([raw[key] boolValue]);
			} else {
				for (NSString *key in keys)
					rights[key] = @NO;
			}
			completion(rights, TGStatusName(status.typeName), canBeEdited, member.tag, nil);
		}];
}

- (void)permissionsOfUser:(int64_t)userId
				  inGroup:(int64_t)chatId
			   completion:(void (^)(NSDictionary *, BOOL, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetChatMember alloc] initWithChatId:chatId
		memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]]
		typedCompletion:^(TDChatMember *member, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, NO, 0, error);
				return;
			}
			NSDictionary *restriction = TGFlattenMemberRestriction(member.status.rawJSON);
			if (![restriction[@"usesChatDefaults"] boolValue]) {
				completion(TGReadFlags(TGDict(restriction[@"permissions"]), TGPermissionKeys()),
					[restriction[@"isRestricted"] boolValue],
					[restriction[@"untilDate"] integerValue], nil);
				return;
			}
			[self defaultPermissionsInGroup:chatId completion:^(NSDictionary *permissions, TDError *defaultError) {
				if (defaultError) {
					completion(nil, NO, 0, defaultError);
					return;
				}
				completion(permissions, NO, 0, nil);
			}];
		}];
}

- (void)myAdministratorRightsInGroup:(int64_t)chatId
						  completion:(void (^)(NSDictionary *, NSString *, TDError *))completion {
	[self sendFunction:[[TDGetMe alloc] init] typedCompletion:^(TDUser *user, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, nil, error);
			return;
		}
		if (!user.identifier) {
			completion(nil, nil, TGGroupsFailure(@"Current user is unknown"));
			return;
		}
		[self administratorRightsOfUser:user.identifier inGroup:chatId
			completion:^(NSDictionary *rights, NSString *status, BOOL canBeEdited, NSString *customTitle, TDError *rightsError) {
				completion(rights, status, rightsError);
			}];
	}];
}

- (void)groupMemberCount:(int64_t)chatId completion:(void (^)(NSInteger, TDError *))completion {
	[self groupInfoForChat:chatId completion:^(NSDictionary *info, TDError *error) {
		if (completion)
			completion([info[@"memberCount"] integerValue], error);
	}];
}

- (void)addMembers:(NSArray *)userIds
		   toGroup:(int64_t)chatId
		completion:(void (^)(NSArray *, TDError *))completion {
	if (userIds.count == 0) {
		if (completion)
			completion(@[], nil);
		return;
	}
	if (userIds.count == 1) {
		[self sendFunction:[[TDAddChatMember alloc] initWithChatId:chatId
			userId:[userIds[0] longLongValue] forwardLimit:100]
			typedCompletion:^(TDOk *ok, TDError *error) {
				if (completion)
					completion(@[], error);
			}];
		return;
	}
	NSMutableArray *ids = [NSMutableArray arrayWithCapacity:userIds.count];
	for (NSNumber *userId in userIds)
		[ids addObject:@(userId.longLongValue)];
	[self sendFunction:[[TDAddChatMembers alloc] initWithChatId:chatId userIds:ids]
		typedCompletion:^(TDFailedToAddMembers *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *failed = [NSMutableArray array];
			for (TDFailedToAddMember *entry in result.failedToAddMembers)
				[failed addObject:@(entry.userId)];
			completion(failed, nil);
		}];
}

- (void)removeMember:(int64_t)userId
		   fromGroup:(int64_t)chatId
		  completion:(void (^)(TDError *))completion {
	[self grp_setStatus:[[TDChatMemberStatusLeft alloc] init] ofUser:userId inGroup:chatId completion:completion];
}

- (void)banMember:(int64_t)userId
		  inGroup:(int64_t)chatId
		untilDate:(NSInteger)untilDate
	 revokeMessages:(BOOL)revokeMessages
		completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDBanChatMember alloc] initWithChatId:chatId
		memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
		bannedUntilDate:(int32_t)untilDate revokeMessages:revokeMessages] completion:completion];
}

- (void)unbanMember:(int64_t)userId
			inGroup:(int64_t)chatId
		 completion:(void (^)(TDError *))completion {
	[self grp_setStatus:[[TDChatMemberStatusLeft alloc] init] ofUser:userId inGroup:chatId completion:completion];
}

- (void)deleteAllMessagesFromUser:(int64_t)userId
						  inGroup:(int64_t)chatId
					   completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDDeleteChatMessagesBySender alloc] initWithChatId:chatId
		senderId:[[TDMessageSenderUser alloc] initWithUserId:userId]] completion:completion];
}

- (void)restrictMember:(int64_t)userId
			   inGroup:(int64_t)chatId
		   permissions:(NSDictionary *)permissions
			 untilDate:(NSInteger)untilDate
			completion:(void (^)(TDError *))completion {
	TDChatPermissions *allowed = TGGroupsChatPermissions(permissions);
	if (!allowed) {
		if (completion)
			completion(TGGroupsFailure(@"Invalid chat permissions"));
		return;
	}
	[self grp_setStatus:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES
		restrictedUntilDate:(int32_t)untilDate permissions:allowed]
		ofUser:userId inGroup:chatId completion:completion];
}

#pragma mark - administrators

- (void)administratorsInGroup:(int64_t)chatId
				   completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatAdministrators alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatAdministrators *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatAdministrator *admin in result.administrators) {
				NSDictionary *flat = @{
					@"id" : @(admin.userId),
					@"name" : [self nameForUserId:admin.userId] ?: @"",
					@"customTitle" : admin.customTitle,
					@"isOwner" : @(admin.isOwner),
					@"canBeEdited" : @(admin.canBeEdited),
				};
				if (admin.isOwner)
					[out insertObject:flat atIndex:0];
				else
					[out addObject:flat];
			}
			completion(out, nil);
		}];
}

- (void)promoteMember:(int64_t)userId
			  inGroup:(int64_t)chatId
			   rights:(NSDictionary *)rights
		  customTitle:(NSString *)customTitle
		   completion:(void (^)(TDError *, TDError *))completion {
	TDChatAdministratorRights *adminRights = TGGroupsAdministratorRights(rights);
	if (!adminRights) {
		if (completion)
			completion(TGGroupsFailure(@"Invalid administrator rights"), nil);
		return;
	}
	[self grp_setStatus:[[TDChatMemberStatusAdministrator alloc] initWithCanBeEdited:YES rights:adminRights]
		ofUser:userId inGroup:chatId
		completion:^(TDError *statusError) {
			if (statusError || !customTitle) {
				if (completion)
					completion(statusError, nil);
				return;
			}
			[self setMemberTag:customTitle forUser:userId inGroup:chatId completion:^(TDError *tagError) {
				if (completion)
					completion(nil, tagError);
			}];
		}];
}

- (void)setMemberTag:(NSString *)tag
			 forUser:(int64_t)userId
			 inGroup:(int64_t)chatId
		  completion:(void (^)(TDError *))completion {
	NSString *value = tag ?: @"";
	if (value.length > 16)
		value = TGSafeSubstringToIndex(value, 16);
	[self grp_run:[[TDSetChatMemberTag alloc] initWithChatId:chatId userId:userId tag:value] completion:completion];
}

- (void)dismissAdmin:(int64_t)userId
			 inGroup:(int64_t)chatId
		  completion:(void (^)(TDError *))completion {
	[self grp_setStatus:[[TDChatMemberStatusMember alloc] initWithMemberUntilDate:0] ofUser:userId inGroup:chatId
		completion:completion];
}

- (void)transferOwnershipOfGroup:(int64_t)chatId
						  toUser:(int64_t)userId
						password:(NSString *)password
					  completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDTransferChatOwnership alloc] initWithChatId:chatId userId:userId
		password:password ?: @""] completion:completion];
}

- (void)canTransferOwnershipWithCompletion:(void (^)(TDCanTransferOwnershipResult *, TDError *))completion {
	[self sendFunction:[[TDCanTransferOwnership alloc] init]
		typedCompletion:^(TDCanTransferOwnershipResult *result, TDError *error) {
			if (completion)
				completion(result, error);
		}];
}

- (void)ownerAfterLeavingGroup:(int64_t)chatId
					completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDGetChatOwnerAfterLeaving alloc] initWithChatId:chatId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSString *name = [[NSString stringWithFormat:@"%@ %@", user.firstName, user.lastName]
				stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
			completion(name.length ? name : nil, nil);
		}];
}

#pragma mark - default permissions

- (void)defaultPermissionsInGroup:(int64_t)chatId
					   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self grp_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion(TGReadFlags(chat.permissions.rawJSON ?: @{}, TGPermissionKeys()), nil);
	}];
}

- (void)setDefaultPermissions:(NSDictionary *)permissions
					  inGroup:(int64_t)chatId
				   completion:(void (^)(TDError *))completion {
	TDChatPermissions *allowed = TGGroupsChatPermissions(permissions);
	if (!allowed) {
		if (completion)
			completion(TGGroupsFailure(@"Invalid chat permissions"));
		return;
	}
	[self grp_run:[[TDSetChatPermissions alloc] initWithChatId:chatId permissions:allowed] completion:completion];
}

#pragma mark - public groups

- (void)checkGroupUsername:(NSString *)username
				   forChat:(int64_t)chatId
				completion:(void (^)(TDCheckChatUsernameResult *, TDError *))completion {
	[self sendFunction:[[TDCheckChatUsername alloc] initWithChatId:chatId username:username ?: @""]
		typedCompletion:^(TDCheckChatUsernameResult *result, TDError *error) {
			if (completion)
				completion(result, error);
		}];
}

- (void)setGroupChat:(int64_t)chatId username:(NSString *)username
		  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDSetSupergroupUsername alloc] initWithSupergroupId:supergroupId username:username ?: @""];
	} completion:completion];
}

- (void)setGroupChat:(int64_t)chatId username:(NSString *)username
			  active:(BOOL)active
		  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupUsernameIsActive alloc] initWithSupergroupId:supergroupId
			username:username ?: @"" isActive:active];
	} completion:completion];
}

- (void)reorderUsernames:(NSArray *)usernames forGroup:(int64_t)chatId
			  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDReorderSupergroupActiveUsernames alloc] initWithSupergroupId:supergroupId
			usernames:usernames ?: @[]];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId unrestrictBoostCount:(NSInteger)count
		  completion:(void (^)(TDError *))completion {
	NSInteger clamped = count < 0 ? 0 : (count > 8 ? 8 : count);
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDSetSupergroupUnrestrictBoostCount alloc] initWithSupergroupId:supergroupId
			unrestrictBoostCount:(int32_t)clamped];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId hasAutomaticTranslation:(BOOL)enabled
			 completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupHasAutomaticTranslation alloc] initWithSupergroupId:supergroupId
			hasAutomaticTranslation:enabled];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId mainProfileTab:(NSString *)tab
		completion:(void (^)(TDError *))completion {
	NSString *name = tab.lowercaseString;
	if (!name.length) {
		if (completion)
			completion(TGGroupsFailure(@"Profile tab is empty"));
		return;
	}
	NSString *type = [NSString stringWithFormat:@"profileTab%@",
		TGStringWithFirstCharacterUppercased(name)];
	TDProfileTab *profileTab = [TDProfileTab objectWithJSON:@{@"@type" : type}];
	if (!profileTab) {
		if (completion)
			completion(TGGroupsFailure(@"Unknown profile tab"));
		return;
	}
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDSetSupergroupMainProfileTab alloc] initWithSupergroupId:supergroupId mainProfileTab:profileTab];
	} completion:completion];
}

- (void)createdPublicChatsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetCreatedPublicChats alloc] initWithType:[[TDPublicChatTypeHasUsername alloc] init]]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (NSNumber *chatId in result.chatIds) {
				NSDictionary *info = self.chatsById[chatId];
				[out addObject:@{@"id" : chatId,
					@"title" : TGString(info[@"title"])}];
			}
			completion(out, nil);
		}];
}

#pragma mark - invite links

- (void)primaryInviteLinkForGroup:(int64_t)chatId
					   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self groupInfoForChat:chatId completion:^(NSDictionary *info, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		NSString *existing = TGString(info[@"inviteLink"]);
		if (existing.length) {
			if (completion)
				completion(@{@"link" : existing,
					@"isPrimary" : @YES}, nil);
			return;
		}
		[self replacePrimaryInviteLinkForGroup:chatId completion:completion];
	}];
}

- (void)replacePrimaryInviteLinkForGroup:(int64_t)chatId
							  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self grp_link:[[TDReplacePrimaryChatInviteLink alloc] initWithChatId:chatId] completion:completion];
}

- (void)editInviteLink:(NSString *)inviteLink
			   inGroup:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	createsJoinRequest:(BOOL)createsJoinRequest
			completion:(void (^)(NSDictionary *, TDError *))completion {
	[self grp_link:[[TDEditChatInviteLink alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
		name:name ?: @"" expirationDate:(int32_t)expirationDate
		memberLimit:(int32_t)(createsJoinRequest ? 0 : memberLimit)
		createsJoinRequest:createsJoinRequest] completion:completion];
}

- (void)revokeInviteLink:(NSString *)inviteLink
				 inGroup:(int64_t)chatId
			  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self grp_link:[[TDRevokeChatInviteLink alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""]
		completion:completion];
}

- (void)membersJoinedViaInviteLink:(NSString *)inviteLink
						   inGroup:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatInviteLinkMembers alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
		onlyWithExpiredSubscription:NO offsetMember:nil limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatInviteLinkMembers *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatInviteLinkMember *member in result.members) {
				[out addObject:@{
					@"id" : @(member.userId),
					@"name" : [self nameForUserId:member.userId] ?: @"",
					@"joinedDate" : @(member.joinedChatDate),
					@"approverUserId" : @(member.approverUserId),
				}];
			}
			completion(out, nil);
		}];
}

- (void)inviteLinkCountsInGroup:(int64_t)chatId
					 completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatInviteLinkCounts alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatInviteLinkCounts *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			int64_t myId = [self.me[@"id"] longLongValue];
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatInviteLinkCount *entry in result.inviteLinkCounts) {
				[out addObject:@{
					@"id" : @(entry.userId),
					@"isMe" : @(entry.userId == myId),
					@"name" : [self nameForUserId:entry.userId] ?: @"",
					@"linkCount" : @(entry.inviteLinkCount),
					@"revokedLinkCount" : @(entry.revokedInviteLinkCount),
				}];
			}
			completion(out, nil);
		}];
}

#pragma mark - joining

- (void)processJoinRequestFromUser:(int64_t)userId
						   inGroup:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDProcessChatJoinRequest alloc] initWithChatId:chatId userId:userId approve:approve]
		completion:completion];
}

#pragma mark - group settings

- (void)setGroup:(int64_t)chatId allHistoryAvailable:(BOOL)available
			 completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupIsAllHistoryAvailable alloc] initWithSupergroupId:supergroupId
			isAllHistoryAvailable:available];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId hiddenMembers:(BOOL)hidden
	   completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupHasHiddenMembers alloc] initWithSupergroupId:supergroupId
			hasHiddenMembers:hidden];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId aggressiveAntiSpam:(BOOL)enabled
			completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupHasAggressiveAntiSpamEnabled alloc] initWithSupergroupId:supergroupId
			hasAggressiveAntiSpamEnabled:enabled];
	} completion:completion];
}

- (void)reportSpamMessages:(NSArray *)messageIds inGroup:(int64_t)chatId
				completion:(void (^)(TDError *))completion {
	if (messageIds.count == 0) {
		if (completion)
			completion(TGGroupsFailure(@"No messages selected"));
		return;
	}
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDReportSupergroupSpam alloc] initWithSupergroupId:supergroupId messageIds:messageIds];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId signMessages:(BOOL)sign
	  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupSignMessages alloc] initWithSupergroupId:supergroupId
			signMessages:sign showMessageSender:sign];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId joinToSend:(BOOL)joinToSend
	joinByRequest:(BOOL)joinByRequest
	   completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupJoinToSendMessages alloc] initWithSupergroupId:supergroupId
			joinToSendMessages:joinToSend];
	} completion:^(TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupJoinByRequest alloc] initWithSupergroupId:supergroupId
				joinByRequest:joinByRequest guardBotUserId:0 applyToInviteLinks:NO];
		} completion:completion];
	}];
}

- (void)setGroup:(int64_t)chatId isForum:(BOOL)isForum
	  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupIsForum alloc] initWithSupergroupId:supergroupId isForum:isForum
			hasForumTabs:isForum];
	} completion:completion];
}

- (void)convertGroupToBroadcastGroup:(int64_t)chatId
						  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupIsBroadcastGroup alloc] initWithSupergroupId:supergroupId];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId stickerSetName:(NSString *)name
		completion:(void (^)(TDError *))completion {
	if (name.length == 0) {
		[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
			return [[TDSetSupergroupStickerSet alloc] initWithSupergroupId:supergroupId stickerSetId:0];
		} completion:completion];
		return;
	}
	[self sendFunction:[[TDSearchStickerSet alloc] initWithName:name ignoreCache:NO]
		typedCompletion:^(TDStickerSet *set, TDError *error) {
			if (error) {
				if (completion)
					completion(error);
				return;
			}
			if (!set.identifier) {
				if (completion)
					completion(TGGroupsFailure(@"Sticker set not found"));
				return;
			}
			[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
				return [[TDSetSupergroupStickerSet alloc] initWithSupergroupId:supergroupId
					stickerSetId:set.identifier];
			} completion:completion];
		}];
}

#pragma mark - reporting

- (void)reportGroup:(int64_t)chatId
		   optionId:(NSData *)optionId
			   text:(NSString *)text
		 completion:(void (^)(TDReportChatResult *, TDError *))completion {
	[self sendFunction:[[TDReportChat alloc] initWithChatId:chatId optionId:optionId ?: [NSData data] messageIds:@[]
		text:text ?: @""]
		typedCompletion:^(TDReportChatResult *result, TDError *error) {
			if (completion)
				completion(result, error);
		}];
}

@end
