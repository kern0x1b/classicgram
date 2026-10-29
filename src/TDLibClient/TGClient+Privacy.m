#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+Account.h"
#import "TGClient+Notifications.h"
#import "TGClient+Privacy.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGBase64.h"
#import "TGLocalization.h"
#import "TGPrivacySettingTitle.h"
#import "TGBlockedSender.h"
#import "TGPrivacyRule.h"
#import "TDLib.h"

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

static TDReportReason *TGPrivacyReportReason(NSString *reason) {
	NSDictionary<NSString *, Class> *classes = @{
		@"spam" : [TDReportReasonSpam class],
		@"violence" : [TDReportReasonViolence class],
		@"pornography" : [TDReportReasonPornography class],
		@"childAbuse" : [TDReportReasonChildAbuse class],
		@"copyright" : [TDReportReasonCopyright class],
		@"unrelatedLocation" : [TDReportReasonUnrelatedLocation class],
		@"fake" : [TDReportReasonFake class],
		@"illegalDrugs" : [TDReportReasonIllegalDrugs class],
		@"personalDetails" : [TDReportReasonPersonalDetails class],
	};
	Class reasonClass = classes[reason] ?: [TDReportReasonCustom class];
	return [[reasonClass alloc] init];
}

static NSData *TGPrivacyOptionData(NSString *encoded) {
	return TGBase64Decode(encoded) ?: [NSData data];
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
	return TGPrivacySettingTitle(setting ?: @"");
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
	[self tdGetUserPrivacySettingRulesWithSetting:typed completion:^(TDUserPrivacySettingRules *rules, TDError *error) {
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
	[self tdGetUserPrivacySettingRulesWithSetting:typed completion:^(TDUserPrivacySettingRules *current, TDError *error) {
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
		[self tdSetUserPrivacySettingRulesWithSetting:typed rules:rules completion:^(TDOk *ok, TDError *writeError) {
			if (completion)
				completion(writeError);
		}];
	}];
}

#pragma mark - who may start a chat

- (void)newChatPrivacySettingsWithCompletion:(void (^)(TDNewChatPrivacySettings *settings, TDError *error))completion {
	[self tdGetNewChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *settings, TDError *error) {
		if (completion)
			completion(settings, error);
	}];
}

- (void)tgPrivacyWriteNewChatAllow:(BOOL)allow
						 starCount:(long long)starCount
						completion:(void (^)(TDError *error))completion {
	TDNewChatPrivacySettings *settings = [[TDNewChatPrivacySettings alloc] initWithAllowNewChatsFromUnknownUsers:allow
																					incomingPaidMessageStarCount:starCount];
	[self tdSetNewChatPrivacySettingsWithSettings:settings completion:^(TDOk *ok, TDError *error) {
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
	[self tdGetReadDatePrivacySettingsWithCompletion:^(TDReadDatePrivacySettings *settings, TDError *error) {
		if (completion)
			completion(settings, error);
	}];
}

- (void)setReadDatePrivacyShow:(BOOL)show completion:(void (^)(TDError *error))completion {
	[self tdSetReadDatePrivacySettingsWithSettings:[[TDReadDatePrivacySettings alloc] initWithShowReadDate:show]
										completion:^(TDOk *ok, TDError *error) {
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
	[self tdSetMessageSenderBlockListWithSenderId:sender blockList:blockList completion:^(TDOk *ok, TDError *error) {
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
	[self tdGetBlockedMessageSendersWithBlockList:[[TDBlockListMain alloc] init]
										   offset:(int32_t)offset
											limit:(int32_t)limit
									   completion:^(TDMessageSenders *page, TDError *error) {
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
	TDUpdateUnconfirmedSession *typed = [TDUpdateUnconfirmedSession objectWithJSON:update];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGUnconfirmedSessionDidChangeNotification
					  object:nil
					userInfo:@{@"unconfirmedSessionCount" : @(typed.unconfirmedSessionCount)}];
}

#pragma mark - connected websites

- (void)connectedWebsitesWithCompletion:(void (^)(NSArray<TDConnectedWebsite *> *websites, BOOL failed))completion {
	[self tdGetConnectedWebsitesWithCompletion:^(TDConnectedWebsites *websites, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion([NSArray array], YES);
			return;
		}
		completion(websites.websites, NO);
	}];
}

- (void)disconnectWebsite:(long long)websiteId completion:(void (^)(BOOL))completion {
	[self tdDisconnectWebsiteWithWebsiteId:websiteId completion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error);
	}];
}

- (void)disconnectAllWebsitesWithCompletion:(void (^)(BOOL))completion {
	[self tdDisconnectAllWebsitesWithCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error);
	}];
}

#pragma mark - two-step verification

- (void)passwordStateWithCompletion:(void (^)(TDPasswordState *state))completion {
	[self tdGetPasswordStateWithCompletion:^(TDPasswordState *state, TDError *error) {
		if (completion)
			completion(error ? nil : state);
	}];
}

- (void)setPasswordWithOldPassword:(NSString *)oldPassword
					   newPassword:(NSString *)newPassword
							  hint:(NSString *)hint
					 recoveryEmail:(NSString *)recoveryEmail
						completion:(void (^)(TDPasswordState *state))completion {
	BOOL setsEmail = [recoveryEmail isKindOfClass:[NSString class]] && [recoveryEmail length] > 0;
	[self tdSetPasswordWithOldPassword:oldPassword ?: @""
						 tdNewPassword:newPassword ?: @""
							 tdNewHint:hint ?: @""
			   setRecoveryEmailAddress:setsEmail
			 tdNewRecoveryEmailAddress:setsEmail ? recoveryEmail : @""
							completion:^(TDPasswordState *state, TDError *error) {
								if (completion)
									completion(error ? nil : state);
							}];
}

- (void)disablePasswordWithOldPassword:(NSString *)oldPassword
							completion:(void (^)(BOOL))completion {
	[self setPasswordWithOldPassword:oldPassword
						 newPassword:@""
								hint:@""
					   recoveryEmail:nil
						  completion:^(TDPasswordState *state) {
							  if (completion)
								  completion(state != nil && !state.hasPassword);
						  }];
}

- (void)recoveryEmailWithPassword:(NSString *)password
					   completion:(void (^)(NSString *, NSString *))completion {
	[self tdGetRecoveryEmailAddressWithPassword:password ?: @"" completion:^(TDRecoveryEmailAddress *address, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error.message);
			return;
		}
		completion(address.recoveryEmailAddress ?: @"", nil);
	}];
}

- (void)setRecoveryEmail:(NSString *)email
				password:(NSString *)password
			  completion:(void (^)(TDPasswordState *state))completion {
	[self tdSetRecoveryEmailAddressWithPassword:password ?: @""
					  tdNewRecoveryEmailAddress:email ?: @""
									 completion:^(TDPasswordState *state, TDError *error) {
										 if (completion)
											 completion(error ? nil : state);
									 }];
}

- (void)checkRecoveryEmailCode:(NSString *)code
					completion:(void (^)(TDPasswordState *state))completion {
	[self tdCheckRecoveryEmailAddressCodeWithCode:code ?: @"" completion:^(TDPasswordState *state, TDError *error) {
		if (completion)
			completion(error ? nil : state);
	}];
}

- (void)resendRecoveryEmailCodeWithCompletion:(void (^)(TDPasswordState *state))completion {
	[self tdResendRecoveryEmailAddressCodeWithCompletion:^(TDPasswordState *state, TDError *error) {
		if (completion)
			completion(error ? nil : state);
	}];
}

- (void)cancelRecoveryEmailCodeWithCompletion:(void (^)(TDPasswordState *state))completion {
	[self tdCancelRecoveryEmailAddressVerificationStrictWithCompletion:^(TDPasswordState *state, TDError *error) {
		if (completion)
			completion(error ? nil : state);
	}];
}

#pragma mark - forgotten password

- (void)requestPasswordRecoveryWithCompletion:(void (^)(NSString *, NSInteger))completion {
	[self tdRequestPasswordRecoveryWithCompletion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, 0);
			return;
		}
		completion(info.emailAddressPattern, info.length);
	}];
}

- (void)checkRecoveryCode:(NSString *)code
			   completion:(void (^)(BOOL))completion {
	[self tdCheckPasswordRecoveryCodeWithRecoveryCode:code ?: @"" completion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error);
	}];
}

- (void)recoverPasswordWithCode:(NSString *)code
					newPassword:(NSString *)newPassword
						   hint:(NSString *)hint
					 completion:(void (^)(BOOL))completion {
	[self tdRecoverPasswordWithRecoveryCode:code ?: @"" tdNewPassword:newPassword ?: @"" tdNewHint:hint ?: @""
								 completion:^(TDPasswordState *state, TDError *error) {
									 if (completion)
										 completion(!error);
								 }];
}

- (void)resetPasswordWithCompletion:(void (^)(NSString *, NSInteger))completion {
	[self tdResetPasswordWithCompletion:^(TDResetPasswordResult *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, 0);
			return;
		}
		if ([result isKindOfClass:TDResetPasswordResultPending.class]) {
			completion(@"pending", ((TDResetPasswordResultPending *)result).pendingResetDate);
			return;
		}
		if ([result isKindOfClass:TDResetPasswordResultDeclined.class]) {
			completion(@"declined", ((TDResetPasswordResultDeclined *)result).retryDate);
			return;
		}
		completion(@"ok", 0);
	}];
}

- (void)cancelPasswordResetWithCompletion:(void (^)(BOOL))completion {
	[self tdCancelPasswordResetWithCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error);
	}];
}

#pragma mark - account

- (void)defaultAutoDeleteSecondsWithCompletion:(void (^)(NSInteger, BOOL))completion {
	[self tdGetDefaultMessageAutoDeleteTimeWithCompletion:^(TDMessageAutoDeleteTime *time, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, YES);
			return;
		}
		completion(time.time, NO);
	}];
}

- (void)setDefaultAutoDeleteSeconds:(NSInteger)seconds completion:(void (^)(BOOL))completion {
	[self tdSetDefaultMessageAutoDeleteTimeWithMessageAutoDeleteTime:[[TDMessageAutoDeleteTime alloc] initWithTime:(int32_t)(seconds < 0 ? 0 : seconds)]
														  completion:^(TDOk *ok, TDError *error) {
															  if (completion)
																  completion(!error);
														  }];
}

#pragma mark - reporting

- (void)reportChat:(int64_t)chatId
		messageIds:(NSArray *)messageIds
		  optionId:(NSString *)optionId
			  text:(NSString *)text
		completion:(void (^)(NSDictionary *))completion {
	NSArray *ids = [messageIds isKindOfClass:[NSArray class]] ? messageIds : [NSArray array];
	[self tdReportChatWithChatId:chatId
						optionId:TGPrivacyOptionData(optionId)
					  messageIds:ids
							text:text ?: @""
					  completion:^(TDReportChatResult *result, TDError *error) {
						  if (!completion)
							  return;
						  if (error) {
							  completion(nil);
							  return;
						  }
						  if ([result isKindOfClass:TDReportChatResultOptionRequired.class]) {
							  NSMutableArray *options = [NSMutableArray array];
							  for (TDReportOption *option in ((TDReportChatResultOptionRequired *)result).options) {
								  [options addObject:@{
									  @"id" : TGBase64Encode(option.identifier),
									  @"text" : option.text ?: @"",
								  }];
							  }
							  completion(@{
								  @"status" : @"options",
								  @"title" : ((TDReportChatResultOptionRequired *)result).title ?: @"",
								  @"options" : options,
							  });
							  return;
						  }
						  if ([result isKindOfClass:TDReportChatResultTextRequired.class]) {
							  TDReportChatResultTextRequired *required = (TDReportChatResultTextRequired *)result;
							  completion(@{
								  @"status" : @"text",
								  @"optionId" : TGBase64Encode(required.optionId),
								  @"optional" : @(required.isOptional),
							  });
							  return;
						  }
						  if ([result isKindOfClass:TDReportChatResultMessagesRequired.class]) {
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
	[self tdReportChatPhotoWithChatId:chatId
							   fileId:(int32_t)fileId
							   reason:TGPrivacyReportReason(reason)
								 text:text ?: @""
						   completion:^(TDOk *ok, TDError *error) {
							   if (completion)
								   completion(!error);
						   }];
}

#pragma mark - chat action bar

- (void)actionBarForChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *actionBar))completion {
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil);
			return;
		}
		NSDictionary *actionBar = TGChatActionBarInfo(chat.actionBar.jsonRepresentation);
		completion([actionBar isKindOfClass:[NSDictionary class]] ? actionBar : nil);
	}];
}

- (void)removeActionBarForChat:(int64_t)chatId
					completion:(void (^)(BOOL ok))completion {
	[self tdRemoveChatActionBarWithChatId:chatId completion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error);
	}];
}

@end
