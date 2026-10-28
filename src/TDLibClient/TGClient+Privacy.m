#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+Account.h"
#import "TGClient+Notifications.h"
#import "TGClient+Privacy.h"
#import "TGClient+Sessions.h"
#import "TGClient+TypedAnswer.h"
#import "TGLocalization.h"
#import "TGPrivacySettingTitle.h"
#import "TGStringTruncation.h"
#import "TGBlockedSender.h"
#import "TGPrivacyRule.h"
#import "TDBlockList.h"
#import "TDBlockListMain.h"
#import "TDError.h"
#import "TDGetBlockedMessageSenders.h"
#import "TDGetNewChatPrivacySettings.h"
#import "TDGetReadDatePrivacySettings.h"
#import "TDGetUserPrivacySettingRules.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDMessageSenders.h"
#import "TDNewChatPrivacySettings.h"
#import "TDOk.h"
#import "TDReadDatePrivacySettings.h"
#import "TDSetMessageSenderBlockList.h"
#import "TDSetNewChatPrivacySettings.h"
#import "TDSetReadDatePrivacySettings.h"
#import "TDSetUserPrivacySettingRules.h"
#import "TDUserPrivacySetting.h"
#import "TDUserPrivacySettingAllowCalls.h"
#import "TDUserPrivacySettingAllowChatInvites.h"
#import "TDUserPrivacySettingAllowFindingByPhoneNumber.h"
#import "TDUserPrivacySettingAllowPeerToPeerCalls.h"
#import "TDUserPrivacySettingAllowPrivateVoiceAndVideoNoteMessages.h"
#import "TDUserPrivacySettingAllowUnpaidMessages.h"
#import "TDUserPrivacySettingAutosaveGifts.h"
#import "TDUserPrivacySettingShowBio.h"
#import "TDUserPrivacySettingShowBirthdate.h"
#import "TDUserPrivacySettingShowLinkInForwardedMessages.h"
#import "TDUserPrivacySettingShowPhoneNumber.h"
#import "TDUserPrivacySettingShowProfileAudio.h"
#import "TDUserPrivacySettingShowProfilePhoto.h"
#import "TDUserPrivacySettingShowStatus.h"
#import "TDUserPrivacySettingRules.h"

static NSArray *TGPrivacyArray(id value) {
	if (![value isKindOfClass:[NSArray class]])
		return [NSArray array];
	return value;
}

static NSString *TGPrivacyString(id value) {
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return value;
}

static NSNumber *TGPrivacyBool(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @NO;
	return [value boolValue] ? @YES : @NO;
}

static NSNumber *TGPrivacyNumber(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:[value longLongValue]];
	return @0;
}

static NSDictionary *TGPrivacyPasswordState(NSDictionary *state) {
	if (TGResultIsError(state))
		return nil;
	NSDictionary *codeInfo = state[@"recovery_email_address_code_info"];
	if (![codeInfo isKindOfClass:[NSDictionary class]])
		codeInfo = nil;
	return @{
		@"hasPassword" : TGPrivacyBool(state[@"has_password"]),
		@"hint" : TGPrivacyString(state[@"password_hint"]),
		@"hasRecoveryEmail" : TGPrivacyBool(state[@"has_recovery_email_address"]),
		@"recoveryEmailPattern" : TGPrivacyString(codeInfo[@"email_address_pattern"]),
		@"recoveryCodeLength" : TGPrivacyNumber(codeInfo[@"length"]),
		@"loginEmailPattern" : TGPrivacyString(state[@"login_email_address_pattern"]),
		@"pendingResetDate" : TGPrivacyNumber(state[@"pending_reset_date"]),
	};
}

static const int32_t TGPrivacyFailureCode = 500;

static TDError *TGPrivacyFailure(NSString *reason) {
	NSString *message = [@"privacy " stringByAppendingString:reason];
	return [[TDError alloc] initWithCode:TGPrivacyFailureCode message:message];
}

static NSDictionary<NSString *, Class> *TGPrivacySettingClasses(void) {
	return @{
		@"ShowStatus" : [TDUserPrivacySettingShowStatus class],
		@"ShowProfilePhoto" : [TDUserPrivacySettingShowProfilePhoto class],
		@"ShowBio" : [TDUserPrivacySettingShowBio class],
		@"ShowBirthdate" : [TDUserPrivacySettingShowBirthdate class],
		@"ShowPhoneNumber" : [TDUserPrivacySettingShowPhoneNumber class],
		@"ShowProfileAudio" : [TDUserPrivacySettingShowProfileAudio class],
		@"ShowLinkInForwardedMessages" : [TDUserPrivacySettingShowLinkInForwardedMessages class],
		@"AllowChatInvites" : [TDUserPrivacySettingAllowChatInvites class],
		@"AllowCalls" : [TDUserPrivacySettingAllowCalls class],
		@"AllowPeerToPeerCalls" : [TDUserPrivacySettingAllowPeerToPeerCalls class],
		@"AllowPrivateVoiceAndVideoNoteMessages" : [TDUserPrivacySettingAllowPrivateVoiceAndVideoNoteMessages class],
		@"AllowFindingByPhoneNumber" : [TDUserPrivacySettingAllowFindingByPhoneNumber class],
		@"AutosaveGifts" : [TDUserPrivacySettingAutosaveGifts class],
		@"AllowUnpaidMessages" : [TDUserPrivacySettingAllowUnpaidMessages class],
	};
}

static TDUserPrivacySetting *TGPrivacySettingNamed(NSString *name) {
	Class settingClass = TGPrivacySettingClasses()[name];
	if (!settingClass)
		return nil;
	return [[settingClass alloc] init];
}

static NSString *TGPrivacyReportReasonType(NSString *reason) {
	NSArray *known = @[ @"spam", @"violence", @"pornography", @"childAbuse",
		@"copyright", @"unrelatedLocation", @"fake",
		@"illegalDrugs", @"personalDetails", @"custom" ];
	NSString *name = [TGPrivacyString(reason) length] ? reason : @"custom";
	if (![known containsObject:name])
		name = @"custom";
	return [NSString stringWithFormat:@"reportReason%@",
		TGStringWithFirstCharacterUppercased(name)];
}

@interface TGClient (PrivacyInternal)
- (void)tgPrivacyWriteNewChatAllow:(BOOL)allow
						 starCount:(long long)starCount
						completion:(void (^)(TDError *error))completion;
@end

@implementation TGClient (Privacy)

+ (NSArray *)privacySettingNames {
	return [NSArray arrayWithObjects:
			@"ShowStatus",
		@"ShowProfilePhoto",
		@"ShowBio",
		@"ShowBirthdate",
		@"ShowPhoneNumber",
		@"ShowProfileAudio",
		@"ShowLinkInForwardedMessages",
		@"AllowChatInvites",
		@"AllowCalls",
		@"AllowPeerToPeerCalls",
		@"AllowPrivateVoiceAndVideoNoteMessages",
		@"AllowFindingByPhoneNumber",
		@"AutosaveGifts",
		@"AllowUnpaidMessages",
		nil];
}

+ (NSString *)titleForPrivacySetting:(NSString *)setting {
	return TGPrivacySettingTitle(TGPrivacyString(setting));
}

#pragma mark - privacy rules

- (void)privacyRuleDetailed:(NSString *)setting
				 completion:(void (^)(TGPrivacyRule *rule, TDError *error))completion {
	TDUserPrivacySetting *typed = TGPrivacySettingNamed(setting);
	if (!typed) {
		if (completion)
			completion(nil, TGPrivacyFailure(@"names no known setting"));
		return;
	}
	[self sendFunction:[[TDGetUserPrivacySettingRules alloc] initWithSetting:typed]
		typedCompletion:^(TDUserPrivacySettingRules *rules, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([TGPrivacyRule ruleFromRules:rules], nil);
		}];
}

- (void)setPrivacyRule:(NSString *)setting
					to:(NSString *)value
		  allowedUsers:(NSArray<NSNumber *> *)allowedUserIds
	   restrictedUsers:(NSArray<NSNumber *> *)restrictedUserIds
		  allowedChats:(NSArray<NSNumber *> *)allowedChatIds
	   restrictedChats:(NSArray<NSNumber *> *)restrictedChatIds
			 allowBots:(BOOL)allowBots
		  restrictBots:(BOOL)restrictBots
	 allowPremiumUsers:(BOOL)allowPremiumUsers
			completion:(void (^)(TDError *error))completion {
	TDUserPrivacySetting *typed = TGPrivacySettingNamed(setting);
	if (!typed) {
		if (completion)
			completion(TGPrivacyFailure(@"names no known setting"));
		return;
	}
	TGPrivacyRule *edit = [[TGPrivacyRule alloc] initWithValue:value
												allowedUserIds:allowedUserIds
											 restrictedUserIds:restrictedUserIds
												allowedChatIds:allowedChatIds
											 restrictedChatIds:restrictedChatIds
													 allowBots:allowBots
												  restrictBots:restrictBots
											 allowPremiumUsers:allowPremiumUsers];
	[self sendFunction:[[TDGetUserPrivacySettingRules alloc] initWithSetting:typed]
		typedCompletion:^(TDUserPrivacySettingRules *current, TDError *error) {
			if (error) {
				if (completion)
					completion(error);
				return;
			}
			TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:edit toCurrent:current];
			if (!rules) {
				if (completion)
					completion(TGPrivacyFailure(@"has no rule for the value"));
				return;
			}
			[self sendFunction:[[TDSetUserPrivacySettingRules alloc] initWithSetting:typed rules:rules]
				typedCompletion:^(TDOk *ok, TDError *writeError) {
					if (completion)
						completion(writeError);
				}];
		}];
}

#pragma mark - who may start a chat

- (void)newChatPrivacySettingsWithCompletion:(void (^)(TDNewChatPrivacySettings *settings, TDError *error))completion {
	[self sendFunction:[[TDGetNewChatPrivacySettings alloc] init]
		typedCompletion:^(TDNewChatPrivacySettings *settings, TDError *error) {
			if (completion)
				completion(settings, error);
		}];
}

- (void)tgPrivacyWriteNewChatAllow:(BOOL)allow
						 starCount:(long long)starCount
						completion:(void (^)(TDError *error))completion {
	TDNewChatPrivacySettings *settings = [[TDNewChatPrivacySettings alloc] initWithAllowNewChatsFromUnknownUsers:allow
																	incomingPaidMessageStarCount:starCount];
	[self sendFunction:[[TDSetNewChatPrivacySettings alloc] initWithSettings:settings]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setNewChatPrivacyAllowsUnknownUsers:(BOOL)allow
								 completion:(void (^)(TDError *error))completion {
	[self newChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *current, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[self tgPrivacyWriteNewChatAllow:allow starCount:current.incomingPaidMessageStarCount completion:completion];
	}];
}

- (void)setNewChatPrivacyStarCount:(long long)starCount
						completion:(void (^)(TDError *error))completion {
	[self newChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *current, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[self tgPrivacyWriteNewChatAllow:current.allowNewChatsFromUnknownUsers starCount:starCount completion:completion];
	}];
}

#pragma mark - read-date privacy

- (void)readDatePrivacyShowWithCompletion:(void (^)(TDReadDatePrivacySettings *settings, TDError *error))completion {
	[self sendFunction:[[TDGetReadDatePrivacySettings alloc] init]
		typedCompletion:^(TDReadDatePrivacySettings *settings, TDError *error) {
			if (completion)
				completion(settings, error);
		}];
}

- (void)setReadDatePrivacyShow:(BOOL)show completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDSetReadDatePrivacySettings alloc] initWithSettings:[[TDReadDatePrivacySettings alloc] initWithShowReadDate:show]]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - block list

- (void)setUser:(int64_t)userId
		blocked:(BOOL)blocked
	 completion:(void (^)(TDError *error))completion {
	[self setSender:userId isChat:NO blocked:blocked completion:completion];
}

- (void)setSender:(int64_t)senderId
		   isChat:(BOOL)isChat
		  blocked:(BOOL)blocked
	   completion:(void (^)(TDError *error))completion {
	TDMessageSender *sender = nil;
	if (isChat)
		sender = [[TDMessageSenderChat alloc] initWithChatId:senderId];
	else
		sender = [[TDMessageSenderUser alloc] initWithUserId:senderId];
	TDBlockList *blockList = nil;
	if (blocked)
		blockList = [[TDBlockListMain alloc] init];
	[self sendFunction:[[TDSetMessageSenderBlockList alloc] initWithSenderId:sender blockList:blockList]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (!error) {
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGUserBlockedStateDidChangeNotification
								  object:@(senderId)];
			}
			if (completion)
				completion(error);
		}];
}

- (void)blockedSendersFromOffset:(NSInteger)offset
							   limit:(NSInteger)limit
						  completion:(void (^)(NSArray<TGBlockedSender *> *senders, NSInteger total, TDError *error))completion {
	[self sendFunction:[[TDGetBlockedMessageSenders alloc] initWithBlockList:[[TDBlockListMain alloc] init]
																	  offset:(int32_t)offset
																	   limit:(int32_t)limit]
		typedCompletion:^(TDMessageSenders *page, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			NSMutableArray<TGBlockedSender *> *senders = [NSMutableArray array];
			for (TDMessageSender *sender in page.senders) {
				switch (sender.kind) {
					case TDMessageSenderKindMessageSenderUser: {
						int64_t userId = ((TDMessageSenderUser *)sender).userId;
						[senders addObject:[[TGBlockedSender alloc] initWithSenderId:userId
																			  isChat:NO
																				name:[self nameForUserId:userId]
																			username:[self usernameForUserId:userId]]];
						break;
					}
					case TDMessageSenderKindMessageSenderChat: {
						int64_t chatId = ((TDMessageSenderChat *)sender).chatId;
						[senders addObject:[[TGBlockedSender alloc] initWithSenderId:chatId
																			  isChat:YES
																				name:[self titleForChatId:chatId]
																			username:nil]];
						break;
					}
					default:
						completion(nil, 0, TGPrivacyFailure(@"lists a sender of unknown kind"));
						return;
				}
			}
			completion(senders, page.totalCount, nil);
		}];
}

#pragma mark - sessions

- (void)handleUpdateUnconfirmedSession:(NSDictionary *)update {
	NSDictionary *safe = [update isKindOfClass:[NSDictionary class]] ? update : nil;
	NSNumber *count = TGPrivacyNumber(safe[@"unconfirmed_session_count"]);
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGUnconfirmedSessionDidChangeNotification
					  object:nil
					userInfo:@{@"unconfirmedSessionCount" : count}];
}

#pragma mark - connected websites

- (void)connectedWebsitesWithCompletion:(void (^)(NSArray *, BOOL))completion {
	__weak TGClient *weakSelf = self;
	[self request:@{@"@type" : @"getConnectedWebsites"} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion([NSArray array], YES);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (NSDictionary *site in TGPrivacyArray(result[@"websites"])) {
			if (![site isKindOfClass:[NSDictionary class]])
				continue;
			NSNumber *botId = TGPrivacyNumber(site[@"bot_user_id"]);
			[out addObject:@{
				@"id" : TGPrivacyNumber(site[@"id"]),
				@"domain" : TGPrivacyString(site[@"domain_name"]),
				@"botName" : [weakSelf nameForUserId:[botId longLongValue]] ?: @"",
				@"browser" : TGPrivacyString(site[@"browser"]),
				@"platform" : TGPrivacyString(site[@"platform"]),
				@"ip" : TGPrivacyString(site[@"ip_address"]),
				@"location" : TGPrivacyString(site[@"location"]),
				@"loginDate" : TGPrivacyNumber(site[@"log_in_date"]),
				@"lastActive" : TGPrivacyNumber(site[@"last_active_date"]),
			}];
		}
		completion(out, NO);
	}];
}

- (void)disconnectWebsite:(long long)websiteId completion:(void (^)(BOOL))completion {
	[self request:@{@"@type" : @"disconnectWebsite", @"website_id" : @(websiteId)}
		completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
}

- (void)disconnectAllWebsitesWithCompletion:(void (^)(BOOL))completion {
	[self request:@{@"@type" : @"disconnectAllWebsites"} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

#pragma mark - two-step verification

- (void)passwordStateWithCompletion:(void (^)(NSDictionary *))completion {
	[self request:@{@"@type" : @"getPasswordState"} completion:^(NSDictionary *result) {
		if (completion)
			completion(TGPrivacyPasswordState(result));
	}];
}

- (void)setPasswordWithOldPassword:(NSString *)oldPassword
					   newPassword:(NSString *)newPassword
							  hint:(NSString *)hint
					 recoveryEmail:(NSString *)recoveryEmail
						completion:(void (^)(NSDictionary *))completion {
	BOOL setsEmail = [recoveryEmail isKindOfClass:[NSString class]] && [recoveryEmail length] > 0;
	[self request:@{
		@"@type" : @"setPassword",
		@"old_password" : oldPassword ?: @"",
		@"new_password" : newPassword ?: @"",
		@"new_hint" : hint ?: @"",
		@"set_recovery_email_address" : setsEmail ? @YES : @NO,
		@"new_recovery_email_address" : setsEmail ? recoveryEmail : @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(TGPrivacyPasswordState(result));
	}];
}

- (void)disablePasswordWithOldPassword:(NSString *)oldPassword
							completion:(void (^)(BOOL))completion {
	[self setPasswordWithOldPassword:oldPassword
						 newPassword:@""
								hint:@""
					   recoveryEmail:nil
						  completion:^(NSDictionary *state) {
							  if (completion)
								  completion(state != nil && ![state[@"hasPassword"] boolValue]);
						  }];
}

- (void)recoveryEmailWithPassword:(NSString *)password
					   completion:(void (^)(NSString *, NSString *))completion {
	[self request:@{
		@"@type" : @"getRecoveryEmailAddress",
		@"password" : password ?: @"",
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, TGResultErrorMessage(result));
			return;
		}
		completion(TGPrivacyString(result[@"recovery_email_address"]) ?: @"", nil);
	}];
}

- (void)setRecoveryEmail:(NSString *)email
				password:(NSString *)password
			  completion:(void (^)(NSDictionary *))completion {
	[self request:@{
		@"@type" : @"setRecoveryEmailAddress",
		@"password" : password ?: @"",
		@"new_recovery_email_address" : email ?: @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(TGPrivacyPasswordState(result));
	}];
}

- (void)checkRecoveryEmailCode:(NSString *)code
					completion:(void (^)(NSDictionary *))completion {
	[self request:@{
		@"@type" : @"checkRecoveryEmailAddressCode",
		@"code" : code ?: @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(TGPrivacyPasswordState(result));
	}];
}

- (void)resendRecoveryEmailCodeWithCompletion:(void (^)(NSDictionary *))completion {
	[self request:@{@"@type" : @"resendRecoveryEmailAddressCode"}
		completion:^(NSDictionary *result) {
			if (completion)
				completion(TGPrivacyPasswordState(result));
		}];
}

#pragma mark - forgotten password

- (void)requestPasswordRecoveryWithCompletion:(void (^)(NSString *, NSInteger))completion {
	[self request:@{@"@type" : @"requestPasswordRecovery"} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, 0);
			return;
		}
		completion(TGPrivacyString(result[@"email_address_pattern"]),
			[TGPrivacyNumber(result[@"length"]) integerValue]);
	}];
}

- (void)checkRecoveryCode:(NSString *)code
				completion:(void (^)(BOOL))completion {
	[self request:@{
		@"@type" : @"checkPasswordRecoveryCode",
		@"recovery_code" : code ?: @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

- (void)recoverPasswordWithCode:(NSString *)code
					newPassword:(NSString *)newPassword
						   hint:(NSString *)hint
					 completion:(void (^)(BOOL))completion {
	[self request:@{
		@"@type" : @"recoverPassword",
		@"recovery_code" : code ?: @"",
		@"new_password" : newPassword ?: @"",
		@"new_hint" : hint ?: @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

- (void)resetPasswordWithCompletion:(void (^)(NSString *, NSInteger))completion {
	[self request:@{@"@type" : @"resetPassword"} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, 0);
			return;
		}
		NSString *type = TGPrivacyString(result[@"@type"]);
		if ([type isEqualToString:@"resetPasswordResultPending"]) {
			completion(@"pending", [TGPrivacyNumber(result[@"pending_reset_date"]) integerValue]);
			return;
		}
		if ([type isEqualToString:@"resetPasswordResultDeclined"]) {
			completion(@"declined", [TGPrivacyNumber(result[@"retry_date"]) integerValue]);
			return;
		}
		completion(@"ok", 0);
	}];
}

- (void)cancelPasswordResetWithCompletion:(void (^)(BOOL))completion {
	[self request:@{@"@type" : @"cancelPasswordReset"} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

#pragma mark - account

- (void)defaultAutoDeleteSecondsWithCompletion:(void (^)(NSInteger, BOOL))completion {
	[self request:@{@"@type" : @"getDefaultMessageAutoDeleteTime"}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(0, YES);
				return;
			}
			completion([TGPrivacyNumber(result[@"time"]) integerValue], NO);
		}];
}

- (void)setDefaultAutoDeleteSeconds:(NSInteger)seconds completion:(void (^)(BOOL))completion {
	[self request:@{
		@"@type" : @"setDefaultMessageAutoDeleteTime",
		@"message_auto_delete_time" : @{@"@type" : @"messageAutoDeleteTime",
			@"time" : @(seconds < 0 ? 0 : seconds)},
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

#pragma mark - reporting

- (void)reportChat:(int64_t)chatId
		messageIds:(NSArray *)messageIds
		  optionId:(NSString *)optionId
			  text:(NSString *)text
		completion:(void (^)(NSDictionary *))completion {
	NSArray *ids = [messageIds isKindOfClass:[NSArray class]] ? messageIds : [NSArray array];
	[self request:@{
		@"@type" : @"reportChat",
		@"chat_id" : @(chatId),
		@"option_id" : optionId ?: @"",
		@"message_ids" : ids,
		@"text" : text ?: @"",
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil);
			return;
		}
		NSString *type = TGPrivacyString(result[@"@type"]);
		if ([type isEqualToString:@"reportChatResultOptionRequired"]) {
			NSMutableArray *options = [NSMutableArray array];
			for (NSDictionary *option in TGPrivacyArray(result[@"options"])) {
				if (![option isKindOfClass:[NSDictionary class]])
					continue;
				[options addObject:@{
					@"id" : TGPrivacyString(option[@"id"]),
					@"text" : TGPrivacyString(option[@"text"]),
				}];
			}
			completion(@{
				@"status" : @"options",
				@"title" : TGPrivacyString(result[@"title"]),
				@"options" : options,
			});
			return;
		}
		if ([type isEqualToString:@"reportChatResultTextRequired"]) {
			completion(@{
				@"status" : @"text",
				@"optionId" : TGPrivacyString(result[@"option_id"]),
				@"optional" : TGPrivacyBool(result[@"is_optional"]),
			});
			return;
		}
		if ([type isEqualToString:@"reportChatResultMessagesRequired"]) {
			completion(@{@"status" : @"messages"});
			return;
		}
		completion(@{@"status" : @"ok"});
	}];
}

- (void)reportChatPhoto:(int64_t)chatId
				 fileId:(long long)fileId
				 reason:(NSString *)reason
				   text:(NSString *)text
			 completion:(void (^)(BOOL))completion {
	[self request:@{
		@"@type" : @"reportChatPhoto",
		@"chat_id" : @(chatId),
		@"file_id" : @(fileId),
		@"reason" : @{@"@type" : TGPrivacyReportReasonType(reason)},
		@"text" : text ?: @"",
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

#pragma mark - chat action bar

- (void)actionBarForChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *actionBar))completion {
	[self request:@{@"@type" : @"getChat", @"chat_id" : @(chatId)}
		completion:^(NSDictionary *chat) {
			if (!completion)
				return;
			if (TGResultIsError(chat)) {
				completion(nil);
				return;
			}
			NSDictionary *actionBar = TGChatActionBarInfo(chat[@"action_bar"]);
			completion([actionBar isKindOfClass:[NSDictionary class]] ? actionBar : nil);
		}];
}

- (void)removeActionBarForChat:(int64_t)chatId
					completion:(void (^)(BOOL ok))completion {
	[self request:@{@"@type" : @"removeChatActionBar", @"chat_id" : @(chatId)}
		completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
}

@end
