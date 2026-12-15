#import "TDLib.h"
#import "TGUserStatusDerivation.h"
#import "TGBase64.h"
#import "TGClient+ChatState.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGUserDisplayName.h"
#import "TGClient+Private.h"
#import "TGClient+Groups.h"
#import "TGClient+ChatList.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGGroupsDerivation.h"
#import "TGGroupMemberRow.h"
#import "TGPublicChatEntry.h"
#import "TGUserStatusDerivation.h"

static TDError *TGGroupsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static NSString *TGString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

@interface TGClient (GroupsPrivate)
- (NSArray<TGGroupMemberRow *> *)grp_flattenMembers:(NSArray<TDChatMember *> *)members;
- (void)grp_run:(TDFunction *)function completion:(void (^_Nullable)(TDError *error))completion;
- (void)grp_supergroupOfChat:(int64_t)chatId
				  completion:(void (^)(int64_t supergroupId, TDError *error))completion;
- (void)grp_withSupergroup:(int64_t)chatId
				  function:(TDFunction * (^)(int64_t supergroupId))function
				completion:(void (^_Nullable)(TDError *error))completion;
- (void)grp_setStatus:(TDChatMemberStatus *)status
			   ofUser:(int64_t)userId
			  inGroup:(int64_t)chatId
		   completion:(void (^_Nullable)(TDError *error))completion;
@end

@implementation TGClient (Groups)

#pragma mark - shared plumbing

- (TGGroupMemberRow *)memberRowForChatMember:(TDChatMember *)member {
	TGGroupMemberIdentity identity = TGGroupsMemberIdentity(member.memberId);
	TGGroupMemberStatus status = TGGroupsMemberStatusOf(member.status);

	NSInteger untilDate = 0;
	BOOL canBeEdited = NO;
	if (member.status.kind == TDChatMemberStatusKindChatMemberStatusRestricted) {
		TDChatMemberStatusRestricted *restricted = (TDChatMemberStatusRestricted *)member.status;
		untilDate = restricted.restrictedUntilDate;
	} else if (member.status.kind == TDChatMemberStatusKindChatMemberStatusBanned) {
		untilDate = ((TDChatMemberStatusBanned *)member.status).bannedUntilDate;
	} else if (member.status.kind == TDChatMemberStatusKindChatMemberStatusMember) {
		untilDate = ((TDChatMemberStatusMember *)member.status).memberUntilDate;
	} else if (member.status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator) {
		canBeEdited = ((TDChatMemberStatusAdministrator *)member.status).canBeEdited;
	}

	TDUser *userRecord = identity.isChat ? nil : self.userRecordsById[@(identity.userId)];
	TGUserPresence *presence = userRecord ? [TGUserPresence presenceForStatus:userRecord.status] : nil;
	NSString *displayName = identity.isChat ? ([self cachedTitleForChatId:identity.chatId] ?: TGStr_Contacts_UnknownName())
											: (userRecord ? TGUserDisplayName(userRecord) : TGStr_Contacts_UnknownName());

	TGGroupMemberRow *row = [[TGGroupMemberRow alloc] init];
	row.kind = TGGroupMemberRowKindMember;
	row.identifier = identity.isChat ? identity.chatId : identity.userId;
	row.isChat = identity.isChat;
	row.name = displayName;
	row.status = status;
	row.customTitle = TGString(member.tag);
	row.untilDate = untilDate;
	row.canBeEdited = canBeEdited;
	row.presenceText = TGString(presence.text);
	row.presenceIsOnline = presence.isOnline;
	return row;
}

- (NSArray<TGGroupMemberRow *> *)grp_flattenMembers:(NSArray<TDChatMember *> *)members {
	NSMutableArray<TGGroupMemberRow *> *out = [NSMutableArray array];
	for (TDChatMember *member in members) {
		TGGroupMemberRow *row = [self memberRowForChatMember:member];
		if (row.identifier)
			[out addObject:row];
	}
	return out;
}

- (void)grp_run:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)grp_supergroupOfChat:(int64_t)chatId
				  completion:(void (^)(int64_t supergroupId, TDError *error))completion {
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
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
				  function:(TDFunction * (^)(int64_t supergroupId))function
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
													   memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
														 status:status]
		completion:completion];
}

#pragma mark - creating groups

- (void)upgradeBasicGroupToSupergroup:(int64_t)chatId
						   completion:(void (^)(int64_t, TDError *))completion {
	[self sendFunction:[[TDUpgradeBasicGroupChatToSupergroupChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (completion)
				completion(chat.identifier, error);
		}];
}

#pragma mark - members

- (void)membersInGroup:(int64_t)chatId
				filter:(TGGroupMembersFilter)filter
				offset:(NSInteger)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray<TGGroupMemberRow *> *members, NSInteger totalCount, TDError *error))completion {
	NSInteger wanted = limit > 0 ? limit : 50;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, 0, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
			[self sendFunction:[[TDGetSupergroupMembers alloc] initWithSupergroupId:supergroupId
																			 filter:TGGroupsSupergroupMembersFilter(filter, nil)
																			 offset:(int32_t)offset
																			  limit:(int32_t)wanted]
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
				NSArray<TGGroupMemberRow *> *all = [self grp_flattenMembers:full.members];
				NSMutableArray<TGGroupMemberRow *> *filtered = [NSMutableArray array];
				for (TGGroupMemberRow *member in all) {
					if (filter == TGGroupMembersFilterAdministrators && !member.isAdmin)
						continue;
					if (filter == TGGroupMembersFilterBanned ||
						filter == TGGroupMembersFilterRestricted)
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
					  filter:(TGGroupMembersFilter)filter
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray<TGGroupMemberRow *> *members, TDError *error))completion {
	[self sendFunction:[[TDSearchChatMembers alloc] initWithChatId:chatId query:query ?: @""
															 limit:(int32_t)(limit > 0 ? limit : 50)
															filter:TGGroupsChatMembersFilter(filter)]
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
					  completion:(void (^_Nullable)(NSArray<TDUser *> *candidates, TDError *_Nullable error))completion {
	NSInteger wanted = limit > 0 ? limit : 8;
	__block int64_t myUserId = 0;
	__block NSArray<TGGroupMemberRow *> *rawMembers = nil;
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
	[self searchMembersInGroup:chatId query:(query ?: @"")filter:TGGroupMembersFilterMembers limit:wanted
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
		NSMutableArray<TGGroupMemberRow *> *members = [NSMutableArray arrayWithCapacity:rawMembers.count];
		for (TGGroupMemberRow *member in rawMembers) {
			if (myUserId && member.identifier == myUserId)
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

		[members enumerateObjectsUsingBlock:^(TGGroupMemberRow *member, NSUInteger idx, BOOL *stop) {
			int64_t userId = member.identifier;
			if (!userId) {
				if (--left == 0)
					finish();
				return;
			}
			TDUser *known = self.userRecordsById[@(userId)];
			if (known) {
				candidates[idx] = known;
				if (--left == 0)
					finish();
				return;
			}
			[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
				typedCompletion:^(TDUser *user, TDError *userError) {
					if (userError) {
						failure = failure ?: userError;
					} else {
						[self capUserRegistriesIfNeeded];
						self.userRecordsById[@(userId)] = user;
						candidates[idx] = user;
					}
					if (--left == 0)
						finish();
				}];
		}];
	});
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
															userId:[userIds[0] longLongValue]
													  forwardLimit:100]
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

- (void)banMember:(int64_t)userId
		   inGroup:(int64_t)chatId
		 untilDate:(NSInteger)untilDate
	revokeMessages:(BOOL)revokeMessages
		completion:(void (^)(TDError *))completion {
	[self grp_run:[[TDBanChatMember alloc] initWithChatId:chatId
												 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
										  bannedUntilDate:(int32_t)untilDate
										   revokeMessages:revokeMessages]
		completion:completion];
}

- (void)dismissAdministrator:(int64_t)userId
					 inGroup:(int64_t)chatId
				  completion:(void (^)(TDError *error))completion {
	[self grp_setStatus:[[TDChatMemberStatusMember alloc] initWithMemberUntilDate:0]
				 ofUser:userId
				inGroup:chatId
			 completion:completion];
}

- (void)setMemberRestricted:(int64_t)userId
					inGroup:(int64_t)chatId
				permissions:(TDChatPermissions *)permissions
				 completion:(void (^)(TDError *error))completion {
	[self grp_setStatus:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES restrictedUntilDate:0 permissions:permissions]
				 ofUser:userId
				inGroup:chatId
			 completion:completion];
}

- (void)setMemberLeft:(int64_t)userId
			  inGroup:(int64_t)chatId
		   completion:(void (^)(TDError *error))completion {
	[self grp_setStatus:[[TDChatMemberStatusLeft alloc] init]
				 ofUser:userId
				inGroup:chatId
			 completion:completion];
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
			NSMutableArray<TGGroupMemberRow *> *out = [NSMutableArray array];
			for (TDChatAdministrator *admin in result.administrators) {
				TGGroupMemberRow *row = [[TGGroupMemberRow alloc] init];
				row.identifier = admin.userId;
				row.name = [self nameForUserId:admin.userId] ?: TGStr_Contacts_UnknownName();
				row.status = admin.isOwner ? TGGroupMemberStatusCreator : TGGroupMemberStatusAdministrator;
				row.customTitle = admin.customTitle;
				row.canBeEdited = admin.canBeEdited;
				if (admin.isOwner)
					[out insertObject:row atIndex:0];
				else
					[out addObject:row];
			}
			completion(out, nil);
		}];
}

- (void)promoteMember:(int64_t)userId
			  inGroup:(int64_t)chatId
			   rights:(TDChatAdministratorRights *)rights
		  customTitle:(NSString *)customTitle
		   completion:(void (^)(TDError *, TDError *))completion {
	if (!rights) {
		if (completion)
			completion(TGGroupsFailure(@"Invalid administrator rights"), nil);
		return;
	}
	[self grp_setStatus:[[TDChatMemberStatusAdministrator alloc] initWithCanBeEdited:YES rights:rights]
				 ofUser:userId
				inGroup:chatId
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

#pragma mark - public groups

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

static TDProfileTab *TGGroupsProfileTabForKind(TDProfileTabKind kind) {
	switch (kind) {
		case TDProfileTabKindProfileTabPosts:
			return [[TDProfileTabPosts alloc] init];
		case TDProfileTabKindProfileTabGifts:
			return [[TDProfileTabGifts alloc] init];
		case TDProfileTabKindProfileTabMedia:
			return [[TDProfileTabMedia alloc] init];
		case TDProfileTabKindProfileTabFiles:
			return [[TDProfileTabFiles alloc] init];
		case TDProfileTabKindProfileTabLinks:
			return [[TDProfileTabLinks alloc] init];
		case TDProfileTabKindProfileTabMusic:
			return [[TDProfileTabMusic alloc] init];
		case TDProfileTabKindProfileTabVoice:
			return [[TDProfileTabVoice alloc] init];
		case TDProfileTabKindProfileTabGifs:
			return [[TDProfileTabGifs alloc] init];
		case TDProfileTabKindUnknown:
			return nil;
	}
	return nil;
}

- (void)setGroup:(int64_t)chatId mainProfileTab:(TDProfileTabKind)tab
		completion:(void (^)(TDError *))completion {
	TDProfileTab *profileTab = TGGroupsProfileTabForKind(tab);
	if (!profileTab) {
		if (completion)
			completion(TGGroupsFailure(@"Unknown profile tab"));
		return;
	}
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDSetSupergroupMainProfileTab alloc] initWithSupergroupId:supergroupId mainProfileTab:profileTab];
	} completion:completion];
}

- (void)createdPublicChatsWithCompletion:(void (^)(NSArray<TGPublicChatEntry *> *, TDError *))completion {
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
				TDChat *info = self.chatsById[chatId];
				TGPublicChatEntry *entry = [[TGPublicChatEntry alloc] init];
				entry.chatId = chatId.longLongValue;
				entry.title = TGString(info.title);
				[out addObject:entry];
			}
			completion(out, nil);
		}];
}

#pragma mark - invite links

- (void)inviteLinkCountsInGroup:(int64_t)chatId
					 completion:(void (^)(NSArray<TDChatInviteLinkCount *> *, TDError *))completion {
	[self sendFunction:[[TDGetChatInviteLinkCounts alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatInviteLinkCounts *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(result.inviteLinkCounts, nil);
		}];
}

#pragma mark - joining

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
															   signMessages:sign
														  showMessageSender:sign];
	} completion:completion];
}

- (void)setGroup:(int64_t)chatId isForum:(BOOL)isForum
	  completion:(void (^)(TDError *))completion {
	[self grp_withSupergroup:chatId function:^TDFunction *(int64_t supergroupId) {
		return [[TDToggleSupergroupIsForum alloc] initWithSupergroupId:supergroupId isForum:isForum
														  hasForumTabs:isForum hasForumSidebar:NO];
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
	[self sendFunction:[[TDReportChat alloc] initWithChatId:chatId optionId:optionId messageIds:@[]
													   text:text ?: @""]
		typedCompletion:^(TDReportChatResult *result, TDError *error) {
			if (completion)
				completion(result, error);
		}];
}

@end
