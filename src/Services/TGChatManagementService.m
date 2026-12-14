#import "TGChatDerivation.h"
#import "TGTDLibErrorCodes.h"
#import "TGPreferences.h"
#import "TGMessageModel.h"
#import "TGChatManagementDerivation.h"
#import "TGGroupService.h"
#import "TGSecretChatService.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TDRuntime.h"
#import "TGClient+ChatState.h"
#import "TGUserStatusDerivation.h"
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
#import "TGClient+TDSenders.h"
#import "TGDateUtils.h"
#import "TGFlattenChatManagement.h"
#import "TGFlattenContacts.h"
#import "TGFlattenMessages.h"
#import "TGLocalization.h"
#import "TGTDLibInt64.h"
#import "TGChatManagementService.h"

static TDError *TGCMFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static int64_t TGCMSupergroupIdOf(TDChat *chat) {
	if (chat.type.kind != TDChatTypeKindChatTypeSupergroup)
		return 0;
	return ((TDChatTypeSupergroup *)chat.type).supergroupId;
}

static BOOL TGCMChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

static void TGCMFinishPrimaryInviteLink(TDChatInviteLink *inviteLink, TDError *error, void (^completion)(NSString *link, TDError *error)) {
	if (!completion)
		return;
	if (error) {
		completion(nil, error);
		return;
	}
	NSString *link = inviteLink.inviteLink;
	if (!link.length) {
		completion(nil, [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
		return;
	}
	completion(link, nil);
}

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
@interface TGChatManagementService ()

+ (void)cm_runOk:(TDFunction *)function completion:(void (^)(TDError *error))completion;
+ (void)cm_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion;
+ (void)cm_toggleSupergroupForChat:(int64_t)chatId
						  function:(TDFunction * (^)(int64_t supergroupId))function
						completion:(void (^)(TDError *error))completion;
+ (void)cm_linkRequest:(TDFunction *)function
			completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

@end

@implementation TGChatManagementService

+ (void)cm_runOk:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[[TGClient shared] sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

+ (void)cm_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[[TGClient shared] sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(chat, error);
	}];
}

+ (void)cm_toggleSupergroupForChat:(int64_t)chatId
						  function:(TDFunction * (^)(int64_t supergroupId))function
						completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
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
		[TGChatManagementService cm_runOk:function(supergroupId) completion:completion];
	}];
}

+ (void)setTitle:(NSString *)title forChat:(int64_t)chatId
	  completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDSetChatTitle alloc] initWithChatId:chatId title:title] completion:completion];
}

+ (void)setDescription:(NSString *)description forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDSetChatDescription alloc] initWithChatId:chatId descriptionValue:description]
		completion:completion];
}

+ (void)setPhotoAtPath:(NSString *)path forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	if (!path.length) {
		if (completion)
			completion(TGCMFailure(@"Photo path is empty"));
		return;
	}
	TDInputChatPhotoStatic *photo = [[TDInputChatPhotoStatic alloc]
		initWithPhoto:[[TDInputFileLocal alloc] initWithPath:path]];
	[TGChatManagementService cm_runOk:[[TDSetChatPhoto alloc] initWithChatId:chatId photo:photo] completion:completion];
}

+ (void)removePhotoForChat:(int64_t)chatId completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDSetChatPhoto alloc] initWithChatId:chatId photo:nil] completion:completion];
}

+ (void)permissionsForChat:(int64_t)chatId
				completion:(void (^)(TDChatPermissions *permissions, TDError *error))completion {
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion(chat.permissions, nil);
	}];
}

+ (void)setPermissions:(TDChatPermissions *)permissions forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDSetChatPermissions alloc] initWithChatId:chatId permissions:permissions]
		completion:completion];
}

+ (NSArray *)slowModePresets {
	return @[ @0, @5, @10, @30, @60, @300, @900, @3600 ];
}

+ (void)setSlowModeDelay:(NSInteger)seconds forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	NSInteger allowed = 0;
	for (NSNumber *preset in [TGClient slowModePresets]) {
		if ([preset integerValue] <= seconds)
			allowed = [preset integerValue];
	}
	[TGChatManagementService cm_runOk:[[TDSetChatSlowModeDelay alloc] initWithChatId:chatId slowModeDelay:(int32_t)allowed]
		completion:completion];
}

+ (void)setChat:(int64_t)chatId allHistoryAvailable:(BOOL)available
			 completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_toggleSupergroupForChat:chatId
							function:^TDFunction *(int64_t supergroupId) {
								return [[TDToggleSupergroupIsAllHistoryAvailable alloc] initWithSupergroupId:supergroupId
																					   isAllHistoryAvailable:available];
							}
						  completion:completion];
}

+ (void)setChat:(int64_t)chatId protectedContent:(BOOL)protectedContent
		  completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDToggleChatHasProtectedContent alloc] initWithChatId:chatId
													   hasProtectedContent:protectedContent]
		completion:completion];
}

+ (void)setChat:(int64_t)chatId hiddenMembers:(BOOL)hidden
	   completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_toggleSupergroupForChat:chatId
							function:^TDFunction *(int64_t supergroupId) {
								return [[TDToggleSupergroupHasHiddenMembers alloc] initWithSupergroupId:supergroupId
																					   hasHiddenMembers:hidden];
							}
						  completion:completion];
}

+ (void)setChat:(int64_t)chatId antiSpamEnabled:(BOOL)enabled
		 completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_toggleSupergroupForChat:chatId
							function:^TDFunction *(int64_t supergroupId) {
								return [[TDToggleSupergroupHasAggressiveAntiSpamEnabled alloc] initWithSupergroupId:supergroupId
																					   hasAggressiveAntiSpamEnabled:enabled];
							}
						  completion:completion];
}

+ (void)reportNotSpamMessages:(NSArray *)messageIds inChat:(int64_t)chatId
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
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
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
			[[TGClient shared] sendFunction:[[TDReportSupergroupAntiSpamFalsePositive alloc]
									   initWithSupergroupId:supergroupId
												  messageId:messageId.longLongValue]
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

+ (void)reportAntiSpamFalsePositiveForMessage:(int64_t)messageId
									   inChat:(int64_t)chatId
								   completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_toggleSupergroupForChat:chatId
							function:^TDFunction *(int64_t supergroupId) {
								return [[TDReportSupergroupAntiSpamFalsePositive alloc] initWithSupergroupId:supergroupId
																								   messageId:messageId];
							}
						  completion:completion];
}

+ (void)administratorsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray<TDChatAdministrator *> *administrators, TDError *error))completion {
	if (!completion)
		return;
	[[TGClient shared] sendFunction:[[TDGetChatAdministrators alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatAdministrators *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *owners = [NSMutableArray array];
			NSMutableArray *others = [NSMutableArray array];
			for (TDChatAdministrator *administrator in result.administrators)
				[(administrator.isOwner ? owners : others) addObject:administrator];
			[owners addObjectsFromArray:others];
			completion(owners, nil);
		}];
}

+ (void)myRightsInChat:(int64_t)chatId
			completion:(void (^)(TDChatMemberStatus *status, TDError *error))completion {
	int64_t myId = [TGClient shared].me.identifier;
	if (!myId) {
		if (completion)
			completion(nil, TGCMFailure(@"Current user is unknown"));
		return;
	}
	[[TGClient shared] sendFunction:[[TDGetChatMember alloc] initWithChatId:chatId
													  memberId:[[TDMessageSenderUser alloc] initWithUserId:myId]]
		typedCompletion:^(TDChatMember *member, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(member.status, nil);
		}];
}

+ (void)canManageInviteLinksInChat:(int64_t)chatId
						completion:(void (^)(BOOL canManage, TDError *error))completion {
	[TGChatManagementService myRightsInChat:chatId completion:^(TDChatMemberStatus *status, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, error);
			return;
		}
		completion(TGChatMemberIsOwner(status) || TGChatMemberRights(status).canInviteUsers, nil);
	}];
}

+ (void)cm_linkRequest:(TDFunction *)function
			completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[[TGClient shared] sendFunction:function typedCompletion:completion];
}

+ (void)primaryInviteLinkForChat:(int64_t)chatId
					  completion:(void (^)(NSString *link, TDError *error))completion {
	[[TGClient shared] sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (error) {
			TGCMFinishPrimaryInviteLink(nil, error, completion);
			return;
		}
		TDChatType *type = chat.type;
		if (type.kind == TDChatTypeKindChatTypeSupergroup) {
			[[TGClient shared] sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId]
				typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
					TGCMFinishPrimaryInviteLink(full.inviteLink, fullError, completion);
				}];
		} else if (type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[[TGClient shared] sendFunction:[[TDGetBasicGroupFullInfo alloc] initWithBasicGroupId:((TDChatTypeBasicGroup *)type).basicGroupId]
				typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					TGCMFinishPrimaryInviteLink(full.inviteLink, fullError, completion);
				}];
		} else if (completion) {
			completion(nil, [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
		}
	}];
}

+ (void)replacePrimaryInviteLinkForChat:(int64_t)chatId
							 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[TGChatManagementService cm_linkRequest:[[TDReplacePrimaryChatInviteLink alloc] initWithChatId:chatId] completion:completion];
}

+ (void)inviteLinksForChat:(int64_t)chatId revoked:(BOOL)revoked
				completion:(void (^)(NSArray<TDChatInviteLink *> *links, TDError *error))completion {
	if (!completion)
		return;
	int64_t creatorId = [TGClient shared].me.identifier;
	[[TGClient shared] sendFunction:[[TDGetChatInviteLinks alloc] initWithChatId:chatId creatorUserId:creatorId
														  isRevoked:revoked
														 offsetDate:0
												   offsetInviteLink:@""
															  limit:100]
		typedCompletion:^(TDChatInviteLinks *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			completion(result.inviteLinks, nil);
		}];
}

+ (void)createInviteLinkForChat:(int64_t)chatId
						   name:(NSString *)name
				 expirationDate:(NSInteger)expirationDate
					memberLimit:(NSInteger)memberLimit
			   requiresApproval:(BOOL)requiresApproval
					 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	NSInteger limit = requiresApproval ? 0 : memberLimit;
	[TGChatManagementService cm_linkRequest:[[TDCreateChatInviteLink alloc] initWithChatId:chatId name:name
														 expirationDate:(int32_t)expirationDate
															memberLimit:(int32_t)limit
													 createsJoinRequest:requiresApproval]
			  completion:completion];
}

+ (void)editInviteLink:(NSString *)link
				inChat:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	  requiresApproval:(BOOL)requiresApproval
			completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	NSInteger limit = requiresApproval ? 0 : memberLimit;
	[TGChatManagementService cm_linkRequest:[[TDEditChatInviteLink alloc] initWithChatId:chatId inviteLink:link name:name
													   expirationDate:(int32_t)expirationDate
														  memberLimit:(int32_t)limit
												   createsJoinRequest:requiresApproval]
			  completion:completion];
}

+ (void)createSubscriptionInviteLinkForChat:(int64_t)chatId
									   name:(NSString *)name
								  starCount:(int64_t)starCount
								 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	TDStarSubscriptionPricing *pricing = [[TDStarSubscriptionPricing alloc] initWithPeriod:2592000
																				 starCount:starCount];
	[TGChatManagementService cm_linkRequest:[[TDCreateChatSubscriptionInviteLink alloc] initWithChatId:chatId name:name
																subscriptionPricing:pricing]
			  completion:completion];
}

+ (void)editSubscriptionInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							  name:(NSString *)name
						completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[TGChatManagementService cm_linkRequest:[[TDEditChatSubscriptionInviteLink alloc] initWithChatId:chatId inviteLink:link
																			 name:name]
			  completion:completion];
}

+ (void)revokeInviteLink:(NSString *)link inChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(TGCMFailure(@"Invite link is empty"));
		return;
	}
	[TGChatManagementService cm_runOk:[[TDRevokeChatInviteLink alloc] initWithChatId:chatId inviteLink:link] completion:completion];
}

+ (void)deleteRevokedInviteLink:(NSString *)link inChat:(int64_t)chatId
					 completion:(void (^)(TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(TGCMFailure(@"Invite link is empty"));
		return;
	}
	[TGChatManagementService cm_runOk:[[TDDeleteRevokedChatInviteLink alloc] initWithChatId:chatId inviteLink:link]
		completion:completion];
}

+ (void)deleteAllRevokedInviteLinksInChat:(int64_t)chatId
							   completion:(void (^)(TDError *error))completion {
	int64_t creatorId = [TGClient shared].me.identifier;
	[TGChatManagementService cm_runOk:[[TDDeleteAllRevokedChatInviteLinks alloc] initWithChatId:chatId creatorUserId:creatorId]
		completion:completion];
}

+ (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	[TGChatManagementService membersJoinedViaInviteLink:link
							  inChat:chatId
						 afterMember:nil
							   limit:limit
						  completion:completion];
}

+ (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
					   afterMember:(TDChatInviteLinkMember *)afterMember
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(@[], 0, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[[TGClient shared] sendFunction:[[TDGetChatInviteLinkMembers alloc] initWithChatId:chatId inviteLink:link
											  onlyWithExpiredSubscription:NO
															 offsetMember:afterMember
																	limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatInviteLinkMembers *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], 0, error);
				return;
			}
			completion(result.members, result.totalCount, nil);
		}];
}

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	[TGChatManagementService primaryInviteLinkForChat:chatId completion:^(NSString *link, TDError *error) {
		if (error) {
			if (completion)
				completion(@[], 0, error);
			return;
		}
		[TGChatManagementService membersJoinedViaInviteLink:link inChat:chatId limit:limit completion:completion];
	}];
}

+ (void)previewInviteLink:(NSString *)link
			   completion:(void (^)(TDChatInviteLinkInfo *info, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[[TGClient shared] sendFunction:[[TDCheckChatInviteLink alloc] initWithInviteLink:link]
		typedCompletion:^(TDChatInviteLinkInfo *info, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(info, nil);
		}];
}

+ (void)joinChatByInviteLink:(NSString *)link
				  completion:(void (^)(int64_t chatId, BOOL requestSent, NSString *errorCode, TDError *error))completion {
	if (!link.length) {
		if (completion)
			completion(0, NO, nil, TGCMFailure(@"Invite link is empty"));
		return;
	}
	[[TGClient shared] sendFunction:[[TDJoinChatByInviteLink alloc] initWithInviteLink:link]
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
				case TDChatJoinResultKindChatJoinResultSuccess:
					completion(((TDChatJoinResultSuccess *)result).chatId, NO, nil, nil);
					return;
				case TDChatJoinResultKindUnknown:
					completion(0, NO, nil, TGCMFailure(@"Unknown chat join result"));
					return;
			}
		}];
}

+ (void)inactiveSupergroupChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion {
	if (!completion)
		return;
	[[TGClient shared] sendFunction:[[TDGetInactiveSupergroupChats alloc] init]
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
				[TGChatManagementService cm_chat:[ids[i] longLongValue] completion:^(TDChat *chat, TDError *chatError) {
					if (chatError) {
						finish(chatError);
						return;
					}
					int64_t supergroupId = TGCMSupergroupIdOf(chat);
					if (!supergroupId) {
						finish(TGCMFailure(@"Chat is not a supergroup"));
						return;
					}
					[[TGClient shared] sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:supergroupId]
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

+ (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(TDChatJoinRequest *)offset
					  limit:(NSInteger)limit
				 completion:(void (^)(NSArray<TDChatJoinRequest *> *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error))completion {
	[[TGClient shared] sendFunction:[[TDGetChatJoinRequests alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
															   query:query ?: @""
													   offsetRequest:offset
															   limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatJoinRequests *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], 0, nil, error);
				return;
			}
			completion(result.requests, result.totalCount, result.requests.lastObject, nil);
		}];
}

+ (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDProcessChatJoinRequest alloc] initWithChatId:chatId userId:userId approve:approve]
		completion:completion];
}

+ (void)processAllJoinRequestsInChat:(int64_t)chatId
						  inviteLink:(NSString *)inviteLink
							 approve:(BOOL)approve
						  completion:(void (^)(TDError *error))completion {
	[TGChatManagementService cm_runOk:[[TDProcessChatJoinRequests alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
															 approve:approve]
		completion:completion];
}

+ (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion {
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, error);
			return;
		}
		completion(chat.pendingJoinRequests.totalCount, nil);
	}];
}

+ (void)availableMessageSendersForChat:(int64_t)chatId
							completion:(void (^)(NSArray *senders, TDError *error))completion {
	if (!completion)
		return;
	[[TGClient shared] sendFunction:[[TDGetChatAvailableMessageSenders alloc] initWithChatId:chatId]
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
					done(index, @{@"senderId" : @(senderId),
						@"name" : name.length ? name : (isChat ? TGStr_Chat_SendAsChannelFallback() : TGStr_Chat_SendAsMyAccountFallback()),
						@"isChat" : @(isChat),
						@"needsPremium" : @(needsPremium),
					},
						nil);
				};
				if (entry.sender.kind == TDMessageSenderKindMessageSenderChat) {
					int64_t senderChatId = ((TDMessageSenderChat *)entry.sender).chatId;
					[TGChatManagementService cm_chat:senderChatId completion:^(TDChat *chat, TDError *chatError) {
						if (chatError) {
							done(index, nil, chatError);
							return;
						}
						row(senderChatId, chat.title, YES);
					}];
				} else {
					int64_t senderUserId = TGCMSenderUserId(entry.sender);
					row(senderUserId, [[TGClient shared] nameForUserId:senderUserId], NO);
				}
			}
		}];
}

+ (void)eventLogForChat:(int64_t)chatId
				  query:(NSString *)query
			fromEventId:(int64_t)fromEventId
				  limit:(NSInteger)limit
				filters:(NSArray *)filters
				userIds:(NSArray *)userIds
			 completion:(void (^)(NSArray *events, TDError *error))completion {
	[[TGClient shared] sendFunction:[[TDGetChatEventLog alloc] initWithChatId:chatId query:query ?: @""
													 fromEventId:fromEventId
														   limit:(int32_t)(limit > 0 ? limit : 50)
														 filters:TGCMEventLogFilters(filters)
														 userIds:userIds ?: @[]]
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
				NSString *name = userId ? [[TGClient shared] nameForUserId:userId] : nil;
				if (!name.length)
					name = TGStr_Premium_GiftedTitle_Someone();

				TDChatEventAction *action = event.action;
				TDMessage *message = TGCMEventMessage(action);
				int64_t messageAuthorId = TGCMSenderUserId(message.senderId);
				NSString *messageAuthorName = messageAuthorId ? [[TGClient shared] nameForUserId:messageAuthorId] : nil;
				int64_t targetUserId = TGCMEventTargetUserId(action);
				NSString *targetName = targetUserId ? [[TGClient shared] nameForUserId:targetUserId] : nil;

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

+ (void)canSendInChat:(int64_t)chatId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion {
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		TGClient *strongSelf = [TGClient shared];
		if (!completion)
			return;
		if (error || !strongSelf) {
			completion(NO, NO, nil, 0, YES, NO, error ?: TGCMFailure(@"Client is gone"));
			return;
		}
		TDChatType *type = chat.type;
		BOOL isChannel = type.kind == TDChatTypeKindChatTypeSupergroup && ((TDChatTypeSupergroup *)type).isChannel;

		if (type.kind == TDChatTypeKindChatTypePrivate) {
			int64_t peerUserId = ((TDChatTypePrivate *)type).userId;
			[strongSelf isUserBlocked:peerUserId completion:^(BOOL blocked, TDError *blockError) {
				if (blockError) {
					completion(NO, NO, nil, 0, YES, NO, blockError);
					return;
				}
				completion(!blocked, NO, !blocked ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
			}];
			return;
		}

		if (type.kind == TDChatTypeKindChatTypeSecret) {
			[TGSecretChatService secretChatForChatId:chatId completion:^(TDSecretChat *secret, TDError *secretError) {
				if (secretError) {
					completion(NO, NO, nil, 0, YES, NO, secretError);
					return;
				}
				BOOL canSend = secret.state.kind == TDSecretChatStateKindSecretChatStateReady;
				completion(canSend, NO, canSend ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
			}];
			return;
		}

		[TGChatManagementService myRightsInChat:chatId completion:^(TDChatMemberStatus *status, TDError *rightsError) {
			TGClient *innerSelf = [TGClient shared];
			if (rightsError || !innerSelf) {
				completion(NO, isChannel, nil, 0, YES, NO, rightsError ?: TGCMFailure(@"Client is gone"));
				return;
			}
			if (TGChatMemberIsOwner(status)) {
				completion(YES, isChannel, TGChatAllPermissions(), 0, YES, NO, nil);
				return;
			}
			if (TGChatMemberIsAdministrator(status)) {
				BOOL canSend = isChannel ? TGChatMemberRights(status).canPostMessages : YES;
				completion(canSend, isChannel, canSend ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
				return;
			}

			BOOL isMember = TGChatMemberIsMember(status);
			int64_t myId = innerSelf.me.identifier;
			[TGGroupService permissionsOfUser:myId
								 inGroup:chatId
							  completion:^(TDChatPermissions *permissions, BOOL isRestricted, NSInteger untilDate, TDError *permissionsError) {
								  if (permissionsError) {
									  completion(NO, isChannel, nil, 0, isMember, NO, permissionsError);
									  return;
								  }
								  BOOL canSend = permissions.canSendBasicMessages;
								  int64_t supergroupId = TGCMSupergroupIdOf(chat);
								  if (!isChannel && supergroupId) {
									  [innerSelf sendFunction:[[TDGetSupergroupFullInfo alloc]
																  initWithSupergroupId:supergroupId]
											  typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
												  if (fullError) {
													  completion(NO, isChannel, nil, 0, isMember, NO, fullError);
													  return;
												  }
												  NSInteger slowModeDelay = full.slowModeDelay;
												  innerSelf.slowModeDelayByChatId[@(chatId)] = @(slowModeDelay);
												  completion(canSend, isChannel, nil,
													  TGChatSlowModeSecondsLeft(full.slowModeDelayExpiresIn), isMember, NO, nil);
											  }];
									  return;
								  }
								  innerSelf.slowModeDelayByChatId[@(chatId)] = @0;
								  completion(canSend, isChannel, nil, 0, isMember, NO, nil);
							  }];
		}];
	}];
}

+ (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion {
	BOOL isForum = TGCMChatIsForum([TGClient shared], chatId);
	if (topicId == 0 || !isForum) {
		[TGChatManagementService canSendInChat:chatId completion:completion];
		return;
	}

	[[TGClient shared] forumTopic:(int32_t)topicId inChat:chatId completion:^(TDForumTopic *topic, TDError *error) {
		TGClient *strongSelf = [TGClient shared];
		if (error || !strongSelf) {
			if (completion)
				completion(NO, NO, nil, 0, YES, NO, error ?: TGCMFailure(@"Client is gone"));
			return;
		}
		BOOL topicClosed = topic.info.isClosed;
		BOOL topicIsOutgoing = topic.info.isOutgoing;
		[TGChatManagementService myRightsInChat:chatId completion:^(TDChatMemberStatus *status, TDError *rightsError) {
			TGClient *innerSelf = [TGClient shared];
			if (rightsError || !innerSelf) {
				if (completion)
					completion(NO, NO, nil, 0, YES, NO, rightsError ?: TGCMFailure(@"Client is gone"));
				return;
			}
			BOOL canManageTopics = TGChatMemberIsOwner(status) || TGChatMemberRights(status).canManageTopics;
			[TGChatManagementService canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL unusedTopicClosed, TDError *sendError) {
				if (sendError) {
					if (completion)
						completion(NO, isChannel, permissions, slowModeSecondsRemaining, isMember, NO, sendError);
					return;
				}
				BOOL canSendDespiteClosed = !topicClosed || topicIsOutgoing || canManageTopics;
				if (completion)
					completion(canSend && canSendDespiteClosed, isChannel, permissions, slowModeSecondsRemaining, isMember, topicClosed, nil);
			}];
		}];
	}];
}

+ (void)deleteChat:(int64_t)chatId {
	[TGChatManagementService deleteChat:chatId revoke:NO completion:nil];
}

+ (void)deleteChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion {
	void (^finish)(TDError *) = ^(TDError *error) {
		if (completion)
			completion(error);
	};
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			finish(error);
			return;
		}
		BOOL isMembership = chat.type.kind == TDChatTypeKindChatTypeSupergroup ||
			chat.type.kind == TDChatTypeKindChatTypeBasicGroup;
		BOOL isPrivate = chat.type.kind == TDChatTypeKindChatTypePrivate;
		[[TGClient shared] sendFunction:[[TDDeleteChatHistory alloc] initWithChatId:chatId removeFromChatList:YES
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
				[TGChatManagementService cm_runOk:[[TDLeaveChat alloc] initWithChatId:chatId] completion:finish];
			}];
	}];
}

+ (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^)(TDError *error))completion {
	TDFunction *function = joined
		? [[TDJoinChat alloc] initWithChatId:chatId]
		: [[TDLeaveChat alloc] initWithChatId:chatId];
	[TGChatManagementService cm_runOk:function completion:completion];
}

+ (void)clearHistoryInChat:(int64_t)chatId {
	[TGChatManagementService clearHistoryInChat:chatId revoke:NO completion:nil];
}

+ (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion {
	BOOL effectiveRevoke = [[TGClient shared] isSecretChat:chatId] ? YES : (revoke && [[TGClient shared] isPrivateChat:chatId]);
	[TGChatManagementService cm_runOk:[[TDDeleteChatHistory alloc] initWithChatId:chatId removeFromChatList:NO revoke:effectiveRevoke]
		completion:completion];
}

+ (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion {
	[TGChatManagementService cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], error);
			return;
		}
		void (^collect)(NSArray *) = ^(NSArray *members) {
			TGClient *strongSelf = [TGClient shared];
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatMember *member in members) {
				int64_t userId = TGCMSenderUserId(member.memberId);
				if (!userId)
					continue;
				[out addObject:@{
					@"id" : @(userId),
					@"name" : [strongSelf nameForUserId:userId] ?: TGStr_Contacts_UnknownName(),
					@"status" : TGCMStatusName(member.status),
				}];
			}
			completion(out, nil);
		};

		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[[TGClient shared] sendFunction:[[TDGetBasicGroupFullInfo alloc]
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
			[[TGClient shared] sendFunction:[[TDGetSupergroupMembers alloc]
									   initWithSupergroupId:((TDChatTypeSupergroup *)chat.type).supergroupId
													 filter:[[TDSupergroupMembersFilterRecent alloc] init]
													 offset:0
													  limit:50]
				   typedCompletion:^(TDChatMembers *result, TDError *membersError) {
					   if (membersError) {
						   completion(@[], membersError);
						   return;
					   }
					   collect(result.members);
				   }];
			return;
		}
		completion(@[], TGCMFailure(@"Chat has no member list"));
	}];
}

@end
