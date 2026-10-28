#import "TDError.h"
#import "TDOk.h"
#import "TGClient+ChatState.h"
#import "TGFlattenBusiness.h"
#import "TGStrings.h"
#import "TGChatPositions.h"
#import "TGClient+ChatManagement.h"
#import "TGMessageTopic.h"
#import "TGClient+Contacts.h"
#import "TGClient+Groups.h"
#import "TGClient+Forums.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGDateUtils.h"
#import "TGFlattenChatManagement.h"
#import "TGFlattenContacts.h"
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGTDLibInt64.h"
#import "TDChat.h"
#import "TDChatAdministrator.h"
#import "TDChatAdministrators.h"
#import "TDChatAdministratorRights.h"
#import "TDChatInviteLink.h"
#import "TDChatInviteLinkInfo.h"
#import "TDChatInviteLinkMember.h"
#import "TDChatInviteLinkMembers.h"
#import "TDChatInviteLinks.h"
#import "TDChatJoinRequest.h"
#import "TDChatJoinRequests.h"
#import "TDChatJoinRequestsInfo.h"
#import "TDChatJoinResult.h"
#import "TDChatJoinResultDeclined.h"
#import "TDChatJoinResultGuardBotApprovalRequired.h"
#import "TDChatJoinResultRequestSent.h"
#import "TDChatJoinResultSuccess.h"
#import "TDChatMember.h"
#import "TDChatMembers.h"
#import "TDChatMemberStatus.h"
#import "TDChatMemberStatusAdministrator.h"
#import "TDChatMemberStatusBanned.h"
#import "TDChatMemberStatusCreator.h"
#import "TDChatMemberStatusMember.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDChatPermissions.h"
#import "TDChatType.h"
#import "TDChatTypeBasicGroup.h"
#import "TDChatTypePrivate.h"
#import "TDChatTypeSupergroup.h"
#import "TDBasicGroupFullInfo.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDUsernames.h"
#import "TDInviteLinkChatType.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDMessageTopic.h"
#import "TDStarSubscriptionPricing.h"
#import "TDChatEvent.h"
#import "TDChatEvents.h"
#import "TDChatEventAction.h"
#import "TDChatEventLogFilters.h"
#import "TDChatListArchive.h"
#import "TDChatListMain.h"
#import "TDChatMessageSender.h"
#import "TDChatMessageSenders.h"
#import "TDChats.h"
#import "TDMessageSenders.h"
#import "TDFoundChatMessages.h"
#import "TDSearchMessagesFilterPinned.h"
#import "TDSupergroupMembersFilterRecent.h"
#import "TDUser.h"
#import "TDFormattedText.h"
#import "TDUserFullInfo.h"
#import "TDUserStatus.h"
#import "TDChatMessageSender.h"
#import "TDMessage.h"
#import "TDInputChatPhotoStatic.h"
#import "TDInputFileLocal.h"
#import "TDSetChatPhoto.h"
#import "TDSetChatTitle.h"
#import "TDSetChatDescription.h"
#import "TDSetChatPermissions.h"
#import "TDSetChatSlowModeDelay.h"
#import "TDToggleChatHasProtectedContent.h"
#import "TDToggleSupergroupIsAllHistoryAvailable.h"
#import "TDToggleSupergroupJoinByRequest.h"
#import "TDToggleSupergroupJoinToSendMessages.h"
#import "TDToggleSupergroupSignMessages.h"
#import "TDToggleSupergroupHasHiddenMembers.h"
#import "TDToggleSupergroupHasAggressiveAntiSpamEnabled.h"
#import "TDReportSupergroupAntiSpamFalsePositive.h"
#import "TDGetChat.h"
#import "TDGetSupergroup.h"
#import "TDGetSupergroupFullInfo.h"
#import "TDGetBasicGroupFullInfo.h"
#import "TDGetChatAdministrators.h"
#import "TDGetChatMember.h"
#import "TDGetChatInviteLink.h"
#import "TDGetChatInviteLinks.h"
#import "TDGetChatInviteLinkMembers.h"
#import "TDGetChatJoinRequests.h"
#import "TDGetChatEventLog.h"
#import "TDGetChatAvailableMessageSenders.h"
#import "TDGetChatPinnedMessage.h"
#import "TDGetInactiveSupergroupChats.h"
#import "TDGetSupergroupMembers.h"
#import "TDGetUser.h"
#import "TDGetUserFullInfo.h"
#import "TDSearchChatMessages.h"
#import "TDLoadChats.h"
#import "TDJoinChat.h"
#import "TDLeaveChat.h"
#import "TDJoinChatByInviteLink.h"
#import "TDCheckChatInviteLink.h"
#import "TDCreateChatInviteLink.h"
#import "TDEditChatInviteLink.h"
#import "TDCreateChatSubscriptionInviteLink.h"
#import "TDEditChatSubscriptionInviteLink.h"
#import "TDReplacePrimaryChatInviteLink.h"
#import "TDRevokeChatInviteLink.h"
#import "TDDeleteRevokedChatInviteLink.h"
#import "TDDeleteAllRevokedChatInviteLinks.h"
#import "TDProcessChatJoinRequest.h"
#import "TDProcessChatJoinRequests.h"
#import "TDSetChatMessageSender.h"
#import "TDSetChatMessageAutoDeleteTime.h"
#import "TDDeleteChatHistory.h"

static TDError *TGCMFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static TDChatPermissions *TGCMChatPermissions(NSDictionary *flat) {
	BOOL (^flag)(NSString *) = ^BOOL(NSString *key) {
		return [flat[key] boolValue];
	};
	return [[TDChatPermissions alloc] initWithCanSendBasicMessages:flag(@"sendMessages")
		canSendAudios:flag(@"sendAudios")
		canSendDocuments:flag(@"sendDocuments")
		canSendPhotos:flag(@"sendPhotos")
		canSendVideos:flag(@"sendVideos")
		canSendVideoNotes:flag(@"sendVideoNotes")
		canSendVoiceNotes:flag(@"sendVoiceNotes")
		canSendPolls:flag(@"sendPolls")
		canSendOtherMessages:flag(@"sendOther")
		canAddLinkPreviews:flag(@"addLinkPreviews")
		canReactToMessages:flag(@"reactToMessages")
		canEditTag:flag(@"editTag")
		canChangeInfo:flag(@"changeInfo")
		canInviteUsers:flag(@"inviteUsers")
		canPinMessages:flag(@"pinMessages")
		canCreateTopics:flag(@"createTopics")];
}

static int64_t TGCMSupergroupIdOf(TDChat *chat) {
	if (chat.type.kind != TDChatTypeKindChatTypeSupergroup)
		return 0;
	return ((TDChatTypeSupergroup *)chat.type).supergroupId;
}

static BOOL TGCMChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

static NSDictionary *TGCMDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

@implementation TGClient (ChatManagement)

#pragma mark - shared plumbing

- (void)cm_runOk:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)cm_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(chat, error);
	}];
}

- (void)cm_toggleSupergroupForChat:(int64_t)chatId
						   function:(TDFunction *(^)(int64_t supergroupId))function
						 completion:(void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		int64_t supergroupId = TGCMSupergroupIdOf(chat);
		if (!supergroupId) {
			if (completion)
				completion(TGCMFailure(@"Chat is not a supergroup"));
			return;
		}
		[weakSelf cm_runOk:function(supergroupId) completion:completion];
	}];
}

#pragma mark - title, description, photo

- (void)setTitle:(NSString *)title forChat:(int64_t)chatId
	  completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDSetChatTitle alloc] initWithChatId:chatId title:title ?: @""] completion:completion];
}

- (void)setDescription:(NSString *)description forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDSetChatDescription alloc] initWithChatId:chatId descriptionValue:description ?: @""]
		completion:completion];
}

- (void)setPhotoAtPath:(NSString *)path forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	if (!path.length) {
		if (completion)
			completion(TGCMFailure(@"Photo path is empty"));
		return;
	}
	TDInputChatPhotoStatic *photo = [[TDInputChatPhotoStatic alloc]
		initWithPhoto:[[TDInputFileLocal alloc] initWithPath:path]];
	[self cm_runOk:[[TDSetChatPhoto alloc] initWithChatId:chatId photo:photo] completion:completion];
}

- (void)removePhotoForChat:(int64_t)chatId completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDSetChatPhoto alloc] initWithChatId:chatId photo:nil] completion:completion];
}

#pragma mark - management snapshot

- (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *info, TDError *error))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
			[weakSelf sendFunction:[[TDGetBasicGroupFullInfo alloc] initWithBasicGroupId:basicGroupId]
				   typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(nil, fullError);
						return;
					}
					completion(TGCMManagementInfo(chat, nil, nil, full), nil);
				}];
			return;
		}
		int64_t supergroupId = TGCMSupergroupIdOf(chat);
		if (!supergroupId) {
			completion(TGCMManagementInfo(chat, nil, nil, nil), nil);
			return;
		}
		[weakSelf sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:supergroupId]
			   typedCompletion:^(TDSupergroup *supergroup, TDError *groupError) {
				if (groupError) {
					completion(nil, groupError);
					return;
				}
				[weakSelf sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:supergroupId]
					   typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
						if (fullError) {
							completion(nil, fullError);
							return;
						}
						completion(TGCMManagementInfo(chat, supergroup, full, nil), nil);
					}];
			}];
	}];
}

#pragma mark - permissions

+ (NSArray *)permissionKeys {
	return @[ @"sendMessages", @"sendAudios", @"sendDocuments", @"sendPhotos",
		@"sendVideos", @"sendVideoNotes", @"sendVoiceNotes", @"sendPolls",
		@"sendOther", @"addLinkPreviews", @"reactToMessages", @"editTag",
		@"changeInfo", @"inviteUsers", @"pinMessages", @"createTopics" ];
}

- (void)permissionsForChat:(int64_t)chatId
				completion:(void (^)(NSDictionary *permissions, TDError *error))completion {
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion(TGCMFlatPermissions(chat.permissions), nil);
	}];
}

- (void)setPermissions:(NSDictionary *)permissions forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDSetChatPermissions alloc] initWithChatId:chatId
		permissions:TGCMChatPermissions(permissions)] completion:completion];
}

#pragma mark - slow mode

+ (NSArray *)slowModePresets {
	return @[ @0, @5, @10, @30, @60, @300, @900, @3600 ];
}

- (void)setSlowModeDelay:(NSInteger)seconds forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	NSInteger allowed = 0;
	for (NSNumber *preset in [TGClient slowModePresets]) {
		if ([preset integerValue] <= seconds)
			allowed = [preset integerValue];
	}
	[self cm_runOk:[[TDSetChatSlowModeDelay alloc] initWithChatId:chatId slowModeDelay:(int32_t)allowed]
		completion:completion];
}

#pragma mark - supergroup switches

- (void)setChat:(int64_t)chatId allHistoryAvailable:(BOOL)available
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupIsAllHistoryAvailable alloc] initWithSupergroupId:supergroupId
				isAllHistoryAvailable:available];
		}
		completion:completion];
}

- (void)setChat:(int64_t)chatId joinByRequest:(BOOL)joinByRequest
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupJoinByRequest alloc] initWithSupergroupId:supergroupId
				joinByRequest:joinByRequest guardBotUserId:0 applyToInviteLinks:YES];
		}
		completion:completion];
}

- (void)setChat:(int64_t)chatId joinToSendMessages:(BOOL)joinToSend
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupJoinToSendMessages alloc] initWithSupergroupId:supergroupId
				joinToSendMessages:joinToSend];
		}
		completion:completion];
}

- (void)setChat:(int64_t)chatId signMessages:(BOOL)sign showSender:(BOOL)showSender
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupSignMessages alloc] initWithSupergroupId:supergroupId
				signMessages:sign showMessageSender:sign && showSender];
		}
		completion:completion];
}

- (void)setChat:(int64_t)chatId protectedContent:(BOOL)protectedContent
	 completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDToggleChatHasProtectedContent alloc] initWithChatId:chatId
		hasProtectedContent:protectedContent] completion:completion];
}

- (void)setChat:(int64_t)chatId hiddenMembers:(BOOL)hidden
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupHasHiddenMembers alloc] initWithSupergroupId:supergroupId
				hasHiddenMembers:hidden];
		}
		completion:completion];
}

- (void)setChat:(int64_t)chatId antiSpamEnabled:(BOOL)enabled
	 completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDToggleSupergroupHasAggressiveAntiSpamEnabled alloc] initWithSupergroupId:supergroupId
				hasAggressiveAntiSpamEnabled:enabled];
		}
		completion:completion];
}

- (void)reportNotSpamMessages:(NSArray *)messageIds inChat:(int64_t)chatId
				   completion:(void (^)(NSArray *succeededMessageIds, TDError *error))completion {
	NSMutableArray *ids = [NSMutableArray array];
	for (id raw in messageIds) {
		if ([raw isKindOfClass:NSNumber.class])
			[ids addObject:raw];
	}
	if (!ids.count) {
		if (completion)
			completion(@[], nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		int64_t supergroupId = TGCMSupergroupIdOf(chat);
		if (error || !supergroupId) {
			if (completion)
				completion(@[], error ?: TGCMFailure(@"Chat is not a supergroup"));
			return;
		}
		__block NSInteger remaining = (NSInteger)ids.count;
		__block TDError *firstError = nil;
		NSMutableArray *succeeded = [NSMutableArray array];
		for (NSNumber *messageId in ids) {
			[weakSelf sendFunction:[[TDReportSupergroupAntiSpamFalsePositive alloc]
					initWithSupergroupId:supergroupId messageId:messageId.longLongValue]
				   typedCompletion:^(TDOk *ok, TDError *reportError) {
					if (reportError) {
						if (!firstError)
							firstError = reportError;
					} else {
						[succeeded addObject:messageId];
					}
					remaining--;
					if (remaining <= 0 && completion)
						completion(succeeded, firstError);
				}];
		}
	}];
}

- (void)reportAntiSpamFalsePositiveForMessage:(int64_t)messageId
									   inChat:(int64_t)chatId
								   completion:(void (^)(TDError *error))completion {
	[self cm_toggleSupergroupForChat:chatId
		function:^TDFunction *(int64_t supergroupId) {
			return [[TDReportSupergroupAntiSpamFalsePositive alloc] initWithSupergroupId:supergroupId
				messageId:messageId];
		}
		completion:completion];
}

#pragma mark - administrators and own rights

- (void)administratorsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray *administrators, TDError *error))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatAdministrators alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatAdministrators *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *owners = [NSMutableArray array];
			NSMutableArray *others = [NSMutableArray array];
			for (TDChatAdministrator *administrator in result.administrators) {
				NSDictionary *flat = TGCMFlatAdministrator(administrator,
					[weakSelf nameForUserId:administrator.userId]);
				[(administrator.isOwner ? owners : others) addObject:flat];
			}
			[owners addObjectsFromArray:others];
			completion(owners, nil);
		}];
}

- (void)myRightsInChat:(int64_t)chatId
			completion:(void (^)(NSDictionary *rights, TDError *error))completion {
	int64_t myId = [self.me[@"id"] longLongValue];
	if (!myId) {
		if (completion)
			completion(nil, TGCMFailure(@"Current user is unknown"));
		return;
	}
	[self sendFunction:[[TDGetChatMember alloc] initWithChatId:chatId
			memberId:[[TDMessageSenderUser alloc] initWithUserId:myId]]
		typedCompletion:^(TDChatMember *member, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TDChatMemberStatus *status = member.status;
			NSString *title = member.tag ?: @"";
			if (status.kind == TDChatMemberStatusKindChatMemberStatusCreator) {
				completion(TGCMFlatRights(nil, YES, YES, ((TDChatMemberStatusCreator *)status).isAnonymous, title), nil);
				return;
			}
			if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator) {
				completion(TGCMFlatRights(((TDChatMemberStatusAdministrator *)status).rights, NO, YES, NO, title), nil);
				return;
			}
			BOOL isMember = status.kind == TDChatMemberStatusKindChatMemberStatusMember ||
				status.kind == TDChatMemberStatusKindChatMemberStatusRestricted;
			NSMutableDictionary *out = [TGCMFlatRights(nil, NO, NO, NO, title) mutableCopy];
			out[@"isMember"] = @(isMember);
			completion(out, nil);
		}];
}

- (void)canManageInviteLinksInChat:(int64_t)chatId
						completion:(void (^)(BOOL canManage, TDError *error))completion {
	[self myRightsInChat:chatId completion:^(NSDictionary *rights, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, error);
			return;
		}
		BOOL owner = [rights[@"isOwner"] boolValue];
		BOOL invite = [rights[@"canInviteUsers"] boolValue];
		completion(owner || invite, nil);
	}];
}

#pragma mark - invite links

- (void)cm_linkRequest:(TDFunction *)function
			completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDChatInviteLink *link, TDError *error) {
		if (completion)
			completion(TGCMFlatInviteLink(link), error);
	}];
}

- (void)primaryInviteLinkForChat:(int64_t)chatId
					  completion:(void (^)(NSString *link, TDError *error))completion {
	[self managementInfoForChat:chatId completion:^(NSDictionary *info, TDError *error) {
		if (completion)
			completion(error ? nil : info[@"inviteLink"], error);
	}];
}

- (void)replacePrimaryInviteLinkForChat:(int64_t)chatId
							 completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[self cm_linkRequest:[[TDReplacePrimaryChatInviteLink alloc] initWithChatId:chatId] completion:completion];
}

- (void)inviteLinksForChat:(int64_t)chatId revoked:(BOOL)revoked
				completion:(void (^)(NSArray *links, TDError *error))completion {
	if (!completion)
		return;
	int64_t creatorId = [self.me[@"id"] longLongValue];
	[self sendFunction:[[TDGetChatInviteLinks alloc] initWithChatId:chatId creatorUserId:creatorId
			isRevoked:revoked offsetDate:0 offsetInviteLink:@"" limit:100]
		typedCompletion:^(TDChatInviteLinks *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatInviteLink *link in result.inviteLinks)
				[out addObject:TGCMFlatInviteLink(link)];
			completion(out, nil);
		}];
}

- (void)createInviteLinkForChat:(int64_t)chatId
						   name:(NSString *)name
				 expirationDate:(NSInteger)expirationDate
					memberLimit:(NSInteger)memberLimit
			   requiresApproval:(BOOL)requiresApproval
					 completion:(void (^)(NSDictionary *link, TDError *error))completion {
	NSInteger limit = requiresApproval ? 0 : memberLimit;
	[self cm_linkRequest:[[TDCreateChatInviteLink alloc] initWithChatId:chatId name:name ?: @""
		expirationDate:(int32_t)expirationDate memberLimit:(int32_t)limit
		createsJoinRequest:requiresApproval]
		completion:completion];
}

- (void)editInviteLink:(NSString *)link
				inChat:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	  requiresApproval:(BOOL)requiresApproval
			completion:(void (^)(NSDictionary *link, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	NSInteger limit = requiresApproval ? 0 : memberLimit;
	[self cm_linkRequest:[[TDEditChatInviteLink alloc] initWithChatId:chatId inviteLink:link name:name ?: @""
		expirationDate:(int32_t)expirationDate memberLimit:(int32_t)limit
		createsJoinRequest:requiresApproval]
		completion:completion];
}

- (void)createSubscriptionInviteLinkForChat:(int64_t)chatId
									   name:(NSString *)name
								  starCount:(int64_t)starCount
								 completion:(void (^)(NSDictionary *link, TDError *error))completion {
	TDStarSubscriptionPricing *pricing = [[TDStarSubscriptionPricing alloc] initWithPeriod:2592000
		starCount:starCount];
	[self cm_linkRequest:[[TDCreateChatSubscriptionInviteLink alloc] initWithChatId:chatId name:name ?: @""
		subscriptionPricing:pricing]
		completion:completion];
}

- (void)editSubscriptionInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							  name:(NSString *)name
						completion:(void (^)(NSDictionary *link, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self cm_linkRequest:[[TDEditChatSubscriptionInviteLink alloc] initWithChatId:chatId inviteLink:link
		name:name ?: @""]
		completion:completion];
}

- (void)inviteLink:(NSString *)link inChat:(int64_t)chatId
		completion:(void (^)(NSDictionary *info, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self cm_linkRequest:[[TDGetChatInviteLink alloc] initWithChatId:chatId inviteLink:link] completion:completion];
}

- (void)revokeInviteLink:(NSString *)link inChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self cm_runOk:[[TDRevokeChatInviteLink alloc] initWithChatId:chatId inviteLink:link] completion:completion];
}

- (void)deleteRevokedInviteLink:(NSString *)link inChat:(int64_t)chatId
					 completion:(void (^)(TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self cm_runOk:[[TDDeleteRevokedChatInviteLink alloc] initWithChatId:chatId inviteLink:link]
		completion:completion];
}

- (void)deleteAllRevokedInviteLinksInChat:(int64_t)chatId
							   completion:(void (^)(TDError *error))completion {
	int64_t creatorId = [self.me[@"id"] longLongValue];
	[self cm_runOk:[[TDDeleteAllRevokedChatInviteLinks alloc] initWithChatId:chatId creatorUserId:creatorId]
		completion:completion];
}

- (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray *members, NSInteger total, TDError *error))completion {
	[self membersJoinedViaInviteLink:link
							 inChat:chatId
					   afterUserId:0
					  afterJoinDate:0
							  limit:limit
						 completion:completion];
}

- (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
					   afterUserId:(int64_t)afterUserId
					 afterJoinDate:(NSInteger)afterJoinDate
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray *members, NSInteger total, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(@[], 0, TGCMFailure(@"Invite link is empty"));
		return;
	}
	TDChatInviteLinkMember *offset = nil;
	if (afterUserId != 0)
		offset = [[TDChatInviteLinkMember alloc] initWithUserId:afterUserId joinedChatDate:(int32_t)afterJoinDate
			viaChatFolderInviteLink:NO approverUserId:0];
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatInviteLinkMembers alloc] initWithChatId:chatId inviteLink:link
			onlyWithExpiredSubscription:NO offsetMember:offset limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatInviteLinkMembers *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], 0, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatInviteLinkMember *member in result.members)
				[out addObject:TGCMFlatInviteLinkMember(member, [weakSelf nameForUserId:member.userId])];
			completion(out, result.totalCount, nil);
		}];
}

- (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray *members, NSInteger total, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self primaryInviteLinkForChat:chatId completion:^(NSString *link, TDError *error) {
		if (error) {
			if (completion)
				completion(@[], 0, error);
			return;
		}
		[weakSelf membersJoinedViaInviteLink:link inChat:chatId limit:limit completion:completion];
	}];
}

#pragma mark - joining by link

- (void)previewInviteLink:(NSString *)link
			   completion:(void (^)(NSDictionary *info, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self sendFunction:[[TDCheckChatInviteLink alloc] initWithInviteLink:link]
		typedCompletion:^(TDChatInviteLinkInfo *info, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGCMFlatInviteLinkPreview(info), nil);
		}];
}

- (void)joinChatByInviteLink:(NSString *)link
				  completion:(void (^)(int64_t chatId, BOOL requestSent, NSString *errorCode, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(0, NO, nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[self sendFunction:[[TDJoinChatByInviteLink alloc] initWithInviteLink:link]
		typedCompletion:^(TDChatJoinResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, NO, nil, error);
				return;
			}
			switch (result.kind) {
				case TDChatJoinResultKindChatJoinResultRequestSent:
					completion(0, YES, nil, nil);
					return;
				case TDChatJoinResultKindChatJoinResultGuardBotApprovalRequired:
					completion(0, NO, @"GUARD_BOT_REQUIRED", nil);
					return;
				case TDChatJoinResultKindChatJoinResultDeclined:
					completion(0, NO, @"GUARD_BOT_DECLINED", nil);
					return;
				default:
					completion(((TDChatJoinResultSuccess *)result).chatId, NO, nil, nil);
					return;
			}
		}];
}

- (void)inactiveSupergroupChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetInactiveSupergroupChats alloc] init]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSArray *ids = result.chatIds;
			if (!ids.count) {
				completion(@[], nil);
				return;
			}
			NSMutableArray *chats = [NSMutableArray arrayWithCapacity:ids.count];
			for (NSUInteger i = 0; i < ids.count; i++)
				[chats addObject:[NSNull null]];
			__block NSInteger remaining = (NSInteger)ids.count;
			__block TDError *firstError = nil;
			void (^finish)(TDError *) = ^(TDError *failure) {
				if (failure && !firstError)
					firstError = failure;
				remaining--;
				if (remaining > 0)
					return;
				NSMutableArray *cleaned = [NSMutableArray arrayWithCapacity:chats.count];
				for (id entry in chats)
					if ([entry isKindOfClass:NSDictionary.class])
						[cleaned addObject:entry];
				completion(cleaned, firstError);
			};
			for (NSUInteger i = 0; i < ids.count; i++) {
				NSUInteger index = i;
				[weakSelf cm_chat:[ids[i] longLongValue] completion:^(TDChat *chat, TDError *chatError) {
					if (chatError) {
						finish(chatError);
						return;
					}
					int64_t supergroupId = TGCMSupergroupIdOf(chat);
					if (!supergroupId) {
						finish(TGCMFailure(@"Chat is not a supergroup"));
						return;
					}
					[weakSelf sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:supergroupId]
						typedCompletion:^(TDSupergroup *supergroup, TDError *groupError) {
							if (groupError) {
								finish(groupError);
								return;
							}
							chats[index] = TGCMFlatInactiveChat(chat, supergroup);
							finish(nil);
						}];
				}];
			}
		}];
}

- (void)leaveChatForJoinLimit:(int64_t)chatId completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDLeaveChat alloc] initWithChatId:chatId] completion:completion];
}

#pragma mark - join requests

- (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(NSDictionary *)offsetRequest
					  limit:(NSInteger)limit
				 completion:(void (^)(NSArray *requests, NSInteger total, NSDictionary *nextOffset, TDError *error))completion {
	TDChatJoinRequest *offset = nil;
	if (offsetRequest)
		offset = [[TDChatJoinRequest alloc] initWithUserId:[offsetRequest[@"userId"] longLongValue]
			date:[offsetRequest[@"date"] intValue] bio:offsetRequest[@"bio"] ?: @""];
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatJoinRequests alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
			query:query ?: @"" offsetRequest:offset limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatJoinRequests *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], 0, nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatJoinRequest *request in result.requests)
				[out addObject:TGCMFlatJoinRequest(request, [weakSelf nameForUserId:request.userId])];
			completion(out, result.totalCount, out.lastObject, nil);
		}];
}

- (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDProcessChatJoinRequest alloc] initWithChatId:chatId userId:userId approve:approve]
		completion:completion];
}

- (void)processAllJoinRequestsInChat:(int64_t)chatId
						  inviteLink:(NSString *)inviteLink
							 approve:(BOOL)approve
						  completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDProcessChatJoinRequests alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
		approve:approve]
		completion:completion];
}

- (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion {
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, error);
			return;
		}
		completion(chat.pendingJoinRequests.totalCount, nil);
	}];
}

#pragma mark - send as

- (BOOL)parseMessageSender:(NSDictionary *)sender
				   senderId:(int64_t *)outSenderId
					 isChat:(BOOL *)outIsChat {
	NSDictionary *dict = [sender isKindOfClass:NSDictionary.class] ? sender : @{};
	NSString *type = [dict[@"@type"] isKindOfClass:NSString.class] ? dict[@"@type"] : @"";
	if (TDMessageSenderKindForTypeName(type) == TDMessageSenderKindMessageSenderChat) {
		if (outSenderId)
			*outSenderId = TGTDLibInt64(dict[@"chat_id"]);
		if (outIsChat)
			*outIsChat = YES;
		return YES;
	}
	if (TDMessageSenderKindForTypeName(type) == TDMessageSenderKindMessageSenderUser) {
		if (outSenderId)
			*outSenderId = TGTDLibInt64(dict[@"user_id"]);
		if (outIsChat)
			*outIsChat = NO;
		return YES;
	}
	if (outSenderId)
		*outSenderId = 0;
	if (outIsChat)
		*outIsChat = NO;
	return NO;
}

- (void)availableMessageSendersForChat:(int64_t)chatId
							completion:(void (^)(NSArray *senders, TDError *error))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatAvailableMessageSenders alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatMessageSenders *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSArray *raw = result.senders;
			if (!raw.count) {
				completion(@[], nil);
				return;
			}
			NSMutableArray *out = [NSMutableArray arrayWithCapacity:raw.count];
			for (NSUInteger i = 0; i < raw.count; i++)
				[out addObject:[NSNull null]];
			__block NSInteger remaining = (NSInteger)raw.count;
			__block TDError *firstError = nil;
			void (^done)(NSUInteger, NSDictionary *, TDError *) = ^(NSUInteger index, NSDictionary *row, TDError *failure) {
				if (row)
					out[index] = row;
				if (failure && !firstError)
					firstError = failure;
				remaining--;
				if (remaining > 0)
					return;
				NSMutableArray *cleaned = [NSMutableArray arrayWithCapacity:out.count];
				for (id one in out)
					if ([one isKindOfClass:NSDictionary.class])
						[cleaned addObject:one];
				completion(cleaned, firstError);
			};
			for (NSUInteger i = 0; i < raw.count; i++) {
				TDChatMessageSender *entry = raw[i];
				NSUInteger index = i;
				BOOL needsPremium = entry.needsPremium;
				void (^row)(int64_t, NSString *, BOOL) = ^(int64_t senderId, NSString *name, BOOL isChat) {
					done(index, @{
						@"senderId" : @(senderId),
						@"name" : name.length ? name : (isChat
							? TGStr_Chat_SendAsChannelFallback()
							: TGStr_Chat_SendAsMyAccountFallback()),
						@"isChat" : @(isChat),
						@"needsPremium" : @(needsPremium),
					}, nil);
				};
				if (entry.sender.kind == TDMessageSenderKindMessageSenderChat) {
					int64_t senderChatId = ((TDMessageSenderChat *)entry.sender).chatId;
					[weakSelf cm_chat:senderChatId completion:^(TDChat *chat, TDError *chatError) {
						if (chatError) {
							done(index, nil, chatError);
							return;
						}
						row(senderChatId, chat.title, YES);
					}];
				} else {
					int64_t senderUserId = TGCMSenderUserId(entry.sender);
					row(senderUserId, [weakSelf nameForUserId:senderUserId], NO);
				}
			}
		}];
}

- (void)currentMessageSenderForChat:(int64_t)chatId
						 completion:(void (^)(int64_t senderId, BOOL isChat, TDError *error))completion {
	if (!completion)
		return;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(0, NO, error);
			return;
		}
		BOOL isChat = chat.messageSenderId.kind == TDMessageSenderKindMessageSenderChat;
		int64_t senderId = isChat ? ((TDMessageSenderChat *)chat.messageSenderId).chatId
			: TGCMSenderUserId(chat.messageSenderId);
		completion(senderId, isChat, nil);
	}];
}

- (void)setMessageSenderId:(int64_t)senderId
					isChat:(BOOL)isChat
				   forChat:(int64_t)chatId
				completion:(void (^)(TDError *error))completion {
	TDMessageSender *sender = isChat
		? [[TDMessageSenderChat alloc] initWithChatId:senderId]
		: [[TDMessageSenderUser alloc] initWithUserId:senderId];
	[self cm_runOk:[[TDSetChatMessageSender alloc] initWithChatId:chatId messageSenderId:sender] completion:completion];
}

#pragma mark - event log

static TDChatEventLogFilters *TGCMEventLogFilters(NSArray *enabled) {
	BOOL (^on)(NSString *) = ^BOOL(NSString *key) {
		return !enabled || [enabled containsObject:key];
	};
	return [[TDChatEventLogFilters alloc] initWithMessageEdits:on(@"messageEdits")
		messageDeletions:on(@"messageDeletions")
		messagePins:on(@"messagePins")
		memberJoins:on(@"memberJoins")
		memberLeaves:on(@"memberLeaves")
		memberInvites:on(@"memberInvites")
		memberPromotions:on(@"memberPromotions")
		memberRestrictions:on(@"memberRestrictions")
		memberTagChanges:on(@"memberTagChanges")
		infoChanges:on(@"infoChanges")
		settingChanges:on(@"settingChanges")
		inviteLinkChanges:on(@"inviteLinkChanges")
		videoChatChanges:on(@"videoChatChanges")
		forumChanges:on(@"forumChanges")
		subscriptionExtensions:on(@"subscriptionExtensions")];
}

- (void)eventLogForChat:(int64_t)chatId
				  query:(NSString *)query
			fromEventId:(int64_t)fromEventId
				  limit:(NSInteger)limit
				filters:(NSArray *)filters
				userIds:(NSArray *)userIds
			 completion:(void (^)(NSArray *events, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatEventLog alloc] initWithChatId:chatId query:query ?: @""
			fromEventId:fromEventId limit:(int32_t)(limit > 0 ? limit : 50)
			filters:TGCMEventLogFilters(filters) userIds:userIds ?: @[]]
		typedCompletion:^(TDChatEvents *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatEvent *event in result.events) {
				int64_t userId = TGCMSenderUserId(event.memberId);
				NSString *name = userId ? [weakSelf nameForUserId:userId] : nil;
				if (!name.length)
					name = TGStr_Premium_GiftedTitle_Someone();

				TDChatEventAction *action = event.action;
				TDMessage *message = TGCMEventMessage(action);
				int64_t messageAuthorId = TGCMSenderUserId(message.senderId);
				NSString *messageAuthorName = messageAuthorId ? [weakSelf nameForUserId:messageAuthorId] : nil;
				int64_t targetUserId = TGCMEventTargetUserId(action);
				NSString *targetName = targetUserId ? [weakSelf nameForUserId:targetUserId] : nil;

				[out addObject:@{
					@"eventId" : @(event.identifier),
					@"date" : @(event.date),
					@"userId" : @(userId),
					@"name" : name,
					@"action" : TGCMEventActionName(action),
					@"text" : TGCMEventText(action, name, targetName),
					@"messageId" : @(message.identifier),
					@"messageAuthorId" : @(messageAuthorId),
					@"messageAuthorName" : messageAuthorName ?: @"",
					@"canReportNotSpam" : @(TGCMEventCanReportNotSpam(action)),
				}];
			}
			completion(out, nil);
		}];
}

#pragma mark - send gate

- (void)canSendInChat:(int64_t)chatId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, NSDictionary *permissions, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!completion)
			return;
		if (error || !strongSelf) {
			completion(NO, NO, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0),
				error ?: TGCMFailure(@"Client is gone"));
			return;
		}
		TDChatType *type = chat.type;
		BOOL isChannel = type.kind == TDChatTypeKindChatTypeSupergroup && ((TDChatTypeSupergroup *)type).isChannel;

		if (type.kind == TDChatTypeKindChatTypePrivate) {
			int64_t peerUserId = ((TDChatTypePrivate *)type).userId;
			[strongSelf isUserBlocked:peerUserId completion:^(BOOL blocked, TDError *blockError) {
				if (blockError) {
					completion(NO, NO, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0), blockError);
					return;
				}
				completion(!blocked, NO, TGCMFlatComposerPermissions(nil, !blocked, YES, 0, 0), nil);
			}];
			return;
		}

		if (type.kind == TDChatTypeKindChatTypeSecret) {
			[strongSelf canSendInSecretChat:chatId completion:^(BOOL canSend, NSString *secretState, TDError *secretError) {
				if (secretError) {
					completion(NO, NO, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0), secretError);
					return;
				}
				completion(canSend, NO, TGCMFlatComposerPermissions(nil, canSend, YES, 0, 0), nil);
			}];
			return;
		}

		[strongSelf myRightsInChat:chatId completion:^(NSDictionary *rights, TDError *rightsError) {
			TGClient *innerSelf = weakSelf;
			if (rightsError || !innerSelf) {
				completion(NO, isChannel, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0),
					rightsError ?: TGCMFailure(@"Client is gone"));
				return;
			}
			if ([rights[@"isOwner"] boolValue]) {
				completion(YES, isChannel, TGCMFlatComposerPermissions(nil, YES, YES, 0, 0), nil);
				return;
			}
			if ([rights[@"isAdministrator"] boolValue]) {
				BOOL canSend = isChannel ? [rights[@"canPostMessages"] boolValue] : YES;
				completion(canSend, isChannel, TGCMFlatComposerPermissions(nil, canSend, YES, 0, 0), nil);
				return;
			}

			BOOL isMember = [rights[@"isMember"] boolValue];
			int64_t myId = [innerSelf.me[@"id"] longLongValue];
			[innerSelf permissionsOfUser:myId
								  inGroup:chatId
							   completion:^(NSDictionary *permissions, BOOL isRestricted, NSInteger untilDate, TDError *permissionsError) {
								   if (permissionsError) {
									   completion(NO, isChannel, TGCMFlatComposerPermissions(nil, NO, isMember, 0, 0), permissionsError);
									   return;
								   }
								   BOOL canSend = [permissions[@"can_send_basic_messages"] boolValue];
								   int64_t supergroupId = TGCMSupergroupIdOf(chat);
								   if (!isChannel && supergroupId) {
									   [innerSelf sendFunction:[[TDGetSupergroupFullInfo alloc]
											   initWithSupergroupId:supergroupId]
											 typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
												 if (fullError) {
													 completion(NO, isChannel,
														 TGCMFlatComposerPermissions(nil, NO, isMember, 0, 0), fullError);
													 return;
												 }
												 NSInteger slowModeDelay = full.slowModeDelay;
												 double slowModeSecondsRemaining = full.slowModeDelayExpiresIn;
												 NSMutableDictionary *chatInfo = innerSelf.chatsById[@(chatId)];
												 if (!chatInfo) {
													 chatInfo = [NSMutableDictionary dictionary];
													 innerSelf.chatsById[@(chatId)] = chatInfo;
												 }
												 chatInfo[@"slowModeDelay"] = @(slowModeDelay);
												 completion(canSend, isChannel,
													 TGCMFlatComposerPermissions(nil, NO, isMember, slowModeDelay,
														 slowModeSecondsRemaining), nil);
											 }];
									   return;
								   }
								   NSMutableDictionary *chatInfo = innerSelf.chatsById[@(chatId)];
								   if (!chatInfo) {
									   chatInfo = [NSMutableDictionary dictionary];
									   innerSelf.chatsById[@(chatId)] = chatInfo;
								   }
								   chatInfo[@"slowModeDelay"] = @0;
								   completion(canSend, isChannel,
									   TGCMFlatComposerPermissions(nil, NO, isMember, 0, 0), nil);
							   }];
		}];
	}];
}

- (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, NSDictionary *permissions, TDError *error))completion {
	BOOL isForum = TGCMChatIsForum(self, chatId);
	if (topicId == 0 || !isForum) {
		[self canSendInChat:chatId completion:completion];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[self forumTopic:(int32_t)topicId inChat:chatId completion:^(NSDictionary *topic, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (error || !strongSelf) {
			if (completion)
				completion(NO, NO, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0),
					error ?: TGCMFailure(@"Client is gone"));
			return;
		}
		BOOL topicClosed = [topic[@"isClosed"] boolValue];
		BOOL topicIsOutgoing = [topic[@"isOutgoing"] boolValue];
		[strongSelf myRightsInChat:chatId completion:^(NSDictionary *rights, TDError *rightsError) {
			TGClient *innerSelf = weakSelf;
			if (rightsError || !innerSelf) {
				if (completion)
					completion(NO, NO, TGCMFlatComposerPermissions(nil, NO, YES, 0, 0),
						rightsError ?: TGCMFailure(@"Client is gone"));
				return;
			}
			BOOL canManageTopics = [rights[@"canManageTopics"] boolValue];
			[innerSelf canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, NSDictionary *permissions, TDError *sendError) {
				if (sendError) {
					if (completion)
						completion(NO, isChannel, permissions, sendError);
					return;
				}
				NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:permissions];
				merged[@"topicClosed"] = @(topicClosed);
				BOOL canSendDespiteClosed = !topicClosed || topicIsOutgoing || canManageTopics;
				if (completion)
					completion(canSend && canSendDespiteClosed, isChannel, merged, nil);
			}];
		}];
	}];
}

#pragma mark - chat membership and history

- (void)deleteChat:(int64_t)chatId {
	[self deleteChat:chatId revoke:NO completion:nil];
}

- (void)deleteChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion {
	void (^finish)(TDError *) = ^(TDError *error) {
		if (completion)
			completion(error);
	};
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			finish(error);
			return;
		}
		BOOL isMembership = chat.type.kind == TDChatTypeKindChatTypeSupergroup ||
			chat.type.kind == TDChatTypeKindChatTypeBasicGroup;
		BOOL isPrivate = chat.type.kind == TDChatTypeKindChatTypePrivate;
		[self sendFunction:[[TDDeleteChatHistory alloc] initWithChatId:chatId removeFromChatList:YES
				revoke:revoke && isPrivate]
			typedCompletion:^(TDOk *historyOk, TDError *historyError) {
				if (historyError) {
					finish(historyError);
					return;
				}
				if (!isMembership) {
					finish(nil);
					return;
				}
				[self cm_runOk:[[TDLeaveChat alloc] initWithChatId:chatId] completion:finish];
			}];
	}];
}

- (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^)(TDError *error))completion {
	TDFunction *function = joined
		? [[TDJoinChat alloc] initWithChatId:chatId]
		: [[TDLeaveChat alloc] initWithChatId:chatId];
	[self cm_runOk:function completion:completion];
}

- (void)pinnedMessageForChat:(int64_t)chatId
				  completion:(void (^)(NSDictionary *message, TDError *error))completion {
	[self sendFunction:[[TDGetChatPinnedMessage alloc] initWithChatId:chatId]
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (!completion)
				return;
			if (error.code == 404) {
				completion(nil, nil);
				return;
			}
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGFlattenMessage(message.rawJSON, TGCurrentFlattenContext()), nil);
		}];
}

- (void)pinnedMessagesForChat:(int64_t)chatId
					   thread:(int64_t)threadId
				   savedTopic:(int64_t)savedTopicId
				   completion:(void (^)(NSArray *messages, TDError *error))completion {
	if (!completion)
		return;
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, 0, savedTopicId, TGCMChatIsForum(self, chatId));
	[self sendFunction:[[TDSearchChatMessages alloc] initWithChatId:chatId topicId:topic query:@""
			senderId:nil fromMessageId:0 offset:0 limit:100
			filter:[[TDSearchMessagesFilterPinned alloc] init]]
		typedCompletion:^(TDFoundChatMessages *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessage *message in result.messages) {
				NSDictionary *flat = TGFlattenMessage(message.rawJSON, TGCurrentFlattenContext());
				if (flat)
					[out insertObject:flat atIndex:0];
			}
			completion(out, nil);
		}];
}

- (void)userProfile:(int64_t)userId completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:userId]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *wire = full.rawJSON;
			NSString *birthday = TGBirthdateInfo(wire[@"birthdate"])[@"text"] ?: @"";
			completion(@{
				@"bio" : full.bio.text ?: @"",
				@"bioEntities" : TGFlattenEntities(wire[@"bio"][@"entities"]),
				@"commonGroups" : @(full.groupInCommonCount),
				@"birthday" : birthday,

				@"canCall" : @(full.canBeCalled),
				@"canVideoCall" : @(full.supportsVideoCalls),
				@"hasPersonalPhoto" : @(full.personalPhoto != nil),
				@"businessHours" : TGBizOpeningHoursFrom(wire[@"business_info"][@"opening_hours"]) ?: [NSNull null],
			}, nil);
		}];
}

- (void)chatProfile:(int64_t)chatId completion:(void (^)(NSDictionary *info, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			[weakSelf sendFunction:[[TDGetSupergroupFullInfo alloc]
					initWithSupergroupId:((TDChatTypeSupergroup *)chat.type).supergroupId]
				typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(nil, fullError);
						return;
					}
					completion(@{
						@"description" : full.descriptionValue ?: @"",
						@"members" : @(full.memberCount),
						@"admins" : @(full.administratorCount),
						@"inviteLink" : full.inviteLink.inviteLink ?: @"",
					}, nil);
				}];
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[weakSelf sendFunction:[[TDGetBasicGroupFullInfo alloc]
					initWithBasicGroupId:((TDChatTypeBasicGroup *)chat.type).basicGroupId]
				typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(nil, fullError);
						return;
					}
					NSInteger admins = 0;
					for (TDChatMember *member in full.members) {
						TDChatMemberStatusKind kind = member.status.kind;
						if (kind == TDChatMemberStatusKindChatMemberStatusCreator ||
							kind == TDChatMemberStatusKindChatMemberStatusAdministrator)
							admins++;
					}
					completion(@{
						@"description" : full.descriptionValue ?: @"",
						@"members" : @(full.members.count),
						@"admins" : @(admins),
						@"inviteLink" : full.inviteLink.inviteLink ?: @"",
					}, nil);
				}];
			return;
		}
		completion(@{
			@"description" : @"",
			@"members" : @0,
			@"admins" : @0,
			@"inviteLink" : @"",
		}, nil);
	}];
}

- (BOOL)isChatMuted:(int64_t)chatId {
	return [self effectiveMutedForChatInfo:self.chatsById[@(chatId)]];
}

- (BOOL)isPrivateChat:(int64_t)chatId {
	return [self.chatsById[@(chatId)][@"isPrivate"] boolValue];
}

- (void)clearHistoryInChat:(int64_t)chatId {
	[self clearHistoryInChat:chatId revoke:NO completion:nil];
}

- (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion {
	BOOL effectiveRevoke = [self isSecretChat:chatId] ? YES : (revoke && [self isPrivateChat:chatId]);
	[self cm_runOk:[[TDDeleteChatHistory alloc] initWithChatId:chatId removeFromChatList:NO revoke:effectiveRevoke]
		completion:completion];
}

- (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds {
	[self setChat:chatId autoDeleteSeconds:seconds completion:nil];
}

- (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDSetChatMessageAutoDeleteTime alloc] initWithChatId:chatId
		messageAutoDeleteTime:(int32_t)seconds]
		completion:completion];
}

- (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId {
	return [self.chatsById[@(chatId)][@"autoDeleteSeconds"] integerValue];
}

- (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], error);
			return;
		}
		void (^collect)(NSArray *) = ^(NSArray *members) {
			TGClient *strongSelf = weakSelf;
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatMember *member in members) {
				int64_t userId = TGCMSenderUserId(member.memberId);
				if (!userId)
					continue;
				[out addObject:@{
					@"id" : @(userId),
					@"name" : [strongSelf nameForUserId:userId] ?: @"",
					@"status" : TGCMStatusName(member.status),
				}];
			}
			completion(out, nil);
		};

		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[weakSelf sendFunction:[[TDGetBasicGroupFullInfo alloc]
					initWithBasicGroupId:((TDChatTypeBasicGroup *)chat.type).basicGroupId]
				typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(@[], fullError);
						return;
					}
					collect(full.members);
				}];
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			[weakSelf sendFunction:[[TDGetSupergroupMembers alloc]
					initWithSupergroupId:((TDChatTypeSupergroup *)chat.type).supergroupId
					filter:[[TDSupergroupMembersFilterRecent alloc] init] offset:0 limit:50]
				typedCompletion:^(TDChatMembers *result, TDError *membersError) {
					if (membersError) {
						completion(@[], membersError);
						return;
					}
					collect(result.members);
				}];
			return;
		}
		completion(@[], nil);
	}];
}

#pragma mark - chats

- (void)loadChats {
	if (self.chatListComplete)
		return;
	self.chatsAtLastLoad = self.chatsById.count;
	NSLog(@"TGClient: loadChats attempt %lu (have %lu)",
		(unsigned long)self.loadChatsAttempts + 1,
		(unsigned long)self.chatsById.count);
	__weak typeof(self) weakLoader = self;
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListMain alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			TGClient *loader = weakLoader;
			if (!loader)
				return;
			if (error.code == 404) {
				loader.chatListComplete = YES;
				NSLog(@"TGClient: chat list complete (%lu)",
					(unsigned long)loader.chatsById.count);
				[loader dropChatsMissingFromServerList];
			} else if (error) {
				NSLog(@"TGClient: loadChats main list failed: %@", error.message);
			}
		}];
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListArchive alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (error)
				NSLog(@"TGClient: loadChats archive list failed: %@", error.message);
		}];

	self.loadChatsAttempts++;
	if (self.loadChatsAttempts > 12)
		return;

	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGClient *strongSelf = weakSelf;
			if (strongSelf && !strongSelf.chatListComplete)
				[strongSelf loadChats];
		});
}

NSString *TGDraftText(id draftMessage) {
	if (![draftMessage isKindOfClass:NSDictionary.class])
		return @"";
	id text = ((NSDictionary *)draftMessage)[@"content"][@"text"][@"text"];
	return [text isKindOfClass:NSString.class] ? text : @"";
}

- (void)cacheProfilePhoto:(NSDictionary *)user {
	if (self.userPhotosById.count > 2000 || self.userPhotoKeysById.count > 2000) {
		[self.userPhotosById removeAllObjects];
		[self.userPhotoKeysById removeAllObjects];
	}

	NSDictionary *small = TGCMDict(TGCMDict(user[@"profile_photo"])[@"small"]);
	NSNumber *fileId = small[@"id"];
	if (user[@"id"] && fileId)
		self.userPhotosById[user[@"id"]] = fileId;

	NSString *uniqueId = TGCMDict(small[@"remote"])[@"unique_id"];
	if (user[@"id"] && [uniqueId isKindOfClass:NSString.class] && uniqueId.length)
		self.userPhotoKeysById[user[@"id"]] = uniqueId;
}

- (int64_t)savedMessagesChatId {
	int64_t ownId = [self.me[@"id"] longLongValue];
	if (ownId != 0)
		return ownId;
	id remembered = [[NSUserDefaults standardUserDefaults] objectForKey:TGSavedMessagesChatIdKey()];
	return [remembered isKindOfClass:NSNumber.class] ? [remembered longLongValue] : 0;
}

- (void)statusForUser:(int64_t)userId completion:(void (^)(NSString *status, TDError *error))completion {
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGUserStatusInfo(user.rawJSON[@"status"])[@"text"], nil);
		}];
}

- (NSNumber *)photoFileIdForUserId:(int64_t)userId {
	return self.userPhotosById[@(userId)];
}

- (void)resolvePhotoFileIdForUserId:(int64_t)userId
						 completion:(void (^)(NSNumber *fileId, TDError *error))completion {
	NSNumber *known = self.userPhotosById[@(userId)];
	if (known) {
		if (completion)
			completion(known, nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			TGClient *strongSelf = weakSelf;
			if (!strongSelf) {
				completion(nil, TGCMFailure(@"Client is gone"));
				return;
			}
			if (error) {
				completion(nil, error);
				return;
			}
			[strongSelf cacheProfilePhoto:user.rawJSON];
			completion(strongSelf.userPhotosById[@(userId)], nil);
		}];
}

- (NSString *)photoKeyForUserId:(int64_t)userId {
	return self.userPhotoKeysById[@(userId)];
}

@end
