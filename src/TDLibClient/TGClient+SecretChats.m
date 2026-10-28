#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGBase64.h"
#import "TGLocalization.h"
#import "TGSecretChatDerivation.h"
#import "TGStrings.h"
#import "TDChat.h"
#import "TDChatType.h"
#import "TDCloseSecretChat.h"
#import "TDCreateNewSecretChat.h"
#import "TDCreateSecretChat.h"
#import "TDDeleteChatHistory.h"
#import "TDError.h"
#import "TDGetChat.h"
#import "TDGetDefaultMessageAutoDeleteTime.h"
#import "TDGetSecretChat.h"
#import "TDMessageAutoDeleteTime.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDOk.h"
#import "TDSecretChat.h"
#import "TDSetDefaultMessageAutoDeleteTime.h"
#import "TDToggleSessionCanAcceptSecretChats.h"

NSString *const TGSecretChatStateDidChangeNotification = @"TGSecretChatStateDidChangeNotification";

static NSMutableDictionary *TGSecretChatIds(void) {
	static NSMutableDictionary *map = nil;
	if (!map)
		map = [[NSMutableDictionary alloc] init];
	return map;
}

static NSMutableDictionary *TGSecretChatUserIds(void) {
	static NSMutableDictionary *map = nil;
	if (!map)
		map = [[NSMutableDictionary alloc] init];
	return map;
}

static NSDictionary *TGScDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGScString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGScNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @(0);
}

static TDError *TGSecretChatFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

@implementation TGClient (SecretChats)

#pragma mark - internals

- (void)tgSecretRemember:(NSDictionary *)chat {
	NSDictionary *type = TGScDict(chat[@"type"]);
	NSNumber *chatId = TGScNumber(chat[@"id"]);
	if (!type || chatId.longLongValue == 0)
		return;
	if (TDChatTypeKindForTypeName(TGScString(type[@"@type"])) != TDChatTypeKindChatTypeSecret) {
		TGSecretChatIds()[chatId] = @(0);
		return;
	}
	TGSecretChatIds()[chatId] = TGScNumber(type[@"secret_chat_id"]);
	TGSecretChatUserIds()[chatId] = TGScNumber(type[@"user_id"]);
}

- (void)tgSecretRememberType:(TDChatType *)type chatId:(int64_t)chatId {
	TGSecretChatIds()[@(chatId)] = @(TGSecretChatSecretIdForType(type));
	TGSecretChatUserIds()[@(chatId)] = @(TGSecretChatPeerUserIdForType(type));
}

- (void)tgSecretFetchChat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error == nil)
				[self tgSecretRememberType:chat.type chatId:chatId];
			if (completion)
				completion(chat, error);
		}];
}

- (void)tgSecretWithSecretChat:(int64_t)chatId completion:(void (^)(TDSecretChat *secret, TDError *error))completion {
	void (^withSecretId)(int32_t) = ^(int32_t secretId) {
		if (secretId == 0) {
			if (completion)
				completion(nil, TGSecretChatFailure());
			return;
		}
		[self sendFunction:[[TDGetSecretChat alloc] initWithSecretChatId:secretId]
			typedCompletion:^(TDSecretChat *secret, TDError *error) {
				if (completion)
					completion(secret, error);
			}];
	};

	NSNumber *known = TGSecretChatIds()[@(chatId)];
	if (known) {
		withSecretId([known intValue]);
		return;
	}
	[self tgSecretFetchChat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		withSecretId(TGSecretChatSecretIdForType(chat.type));
	}];
}

- (void)tgSecretDeliverInfo:(TDSecretChat *)secret chatId:(int64_t)chatId completion:(void (^)(NSDictionary *info, TDError *error))completion {
	NSDictionary *info = TGSecretChatInfoFrom(secret, chatId, [self nameForUserId:secret.userId]);
	if (completion)
		completion(info, info ? nil : TGSecretChatFailure());
}

#pragma mark - lifecycle

- (void)createSecretChatWithUser:(int64_t)userId
					  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[self sendFunction:[[TDCreateNewSecretChat alloc] initWithUserId:userId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			[self tgSecretRememberType:chat.type chatId:chat.identifier];
			if (TGSecretChatSecretIdForType(chat.type) == 0) {
				if (completion)
					completion(nil, TGSecretChatFailure());
				return;
			}
			[self tgSecretWithSecretChat:chat.identifier completion:^(TDSecretChat *secret, TDError *secretError) {
				if (secretError != nil) {
					if (completion)
						completion(nil, secretError);
					return;
				}
				[self tgSecretDeliverInfo:secret chatId:chat.identifier completion:completion];
			}];
		}];
}

- (void)openSecretChatId:(int)secretChatId
			  completion:(void (^)(int64_t chatId, TDError *error))completion {
	[self sendFunction:[[TDCreateSecretChat alloc] initWithSecretChatId:secretChatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error == nil)
				[self tgSecretRememberType:chat.type chatId:chat.identifier];
			if (completion)
				completion(error == nil ? chat.identifier : 0, error);
		}];
}

- (void)closeSecretChatForChat:(int64_t)chatId
				 deleteHistory:(BOOL)deleteHistory
					completion:(void (^)(TDError *error))completion {
	void (^finish)(int32_t) = ^(int32_t secretId) {
		if (secretId == 0) {
			if (completion)
				completion(TGSecretChatFailure());
			return;
		}
		[self sendFunction:[[TDCloseSecretChat alloc] initWithSecretChatId:secretId]
			typedCompletion:^(__unused TDOk *ok, TDError *closeError) {
				if (closeError != nil || !deleteHistory) {
					if (completion)
						completion(closeError);
					return;
				}
				[self sendFunction:[[TDDeleteChatHistory alloc] initWithChatId:chatId removeFromChatList:YES revoke:YES]
					typedCompletion:^(__unused TDOk *ok, TDError *historyError) {
						if (completion)
							completion(historyError);
					}];
			}];
	};

	int known = [self secretChatIdForChat:chatId];
	if (known != 0) {
		finish(known);
		return;
	}
	[self tgSecretFetchChat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(error);
			return;
		}
		finish(TGSecretChatSecretIdForType(chat.type));
	}];
}

#pragma mark - state

- (int)secretChatIdForChat:(int64_t)chatId {
	NSNumber *known = TGSecretChatIds()[@(chatId)];
	if (known)
		return [known intValue];
	[self tgSecretFetchChat:chatId completion:nil];
	return 0;
}

- (BOOL)isSecretChat:(int64_t)chatId {
	return [self secretChatIdForChat:chatId] != 0;
}

- (int64_t)secretChatUserIdForChat:(int64_t)chatId {
	NSNumber *known = TGSecretChatUserIds()[@(chatId)];
	if (known)
		return known.longLongValue;
	[self tgSecretFetchChat:chatId completion:nil];
	return 0;
}

- (void)secretChatInfoForChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[self tgSecretWithSecretChat:chatId completion:^(TDSecretChat *secret, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		[self tgSecretDeliverInfo:secret chatId:chatId completion:completion];
	}];
}

- (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^)(NSString *status, TDError *error))completion {
	[self secretChatInfoForChat:chatId completion:^(NSDictionary *info, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		switch (TGSecretChatStatusForStateName(info[@"state"], [info[@"isOutbound"] boolValue])) {
			case TGSecretChatStatusNone:
				completion(nil, nil);
				return;
			case TGSecretChatStatusRejected:
				completion(TGStr_DialogList_EncryptionRejected(), nil);
				return;
			case TGSecretChatStatusAwaitingEncryption: {
				NSString *name = [info[@"name"] length] ? info[@"name"] : TGStr_Notification_UnknownUserListLowercase();
				completion(TGStr_DialogList_AwaitingEncryption(name), nil);
				return;
			}
			case TGSecretChatStatusProcessing:
				completion(TGStr_DialogList_EncryptionProcessing(), nil);
				return;
			case TGSecretChatStatusUnknown:
				completion(nil, TGSecretChatFailure());
				return;
		}
	}];
}

- (void)canSendInSecretChat:(int64_t)chatId
				 completion:(void (^)(BOOL canSend, NSString *state, TDError *error))completion {
	[self secretChatInfoForChat:chatId completion:^(NSDictionary *info, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(NO, nil, error);
			return;
		}
		NSString *state = info[@"state"];
		completion([state isEqualToString:@"ready"], state, nil);
	}];
}

#pragma mark - encryption key

- (void)encryptionKeyGridForChat:(int64_t)chatId
					  completion:(void (^)(NSArray *cells, TDError *error))completion {
	[self tgSecretWithSecretChat:chatId completion:^(TDSecretChat *secret, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSArray *cells = TGSecretKeyGridCells(secret.keyHash);
		completion(cells, cells ? nil : TGSecretChatFailure());
	}];
}

- (void)encryptionKeyHashForChat:(int64_t)chatId
					  completion:(void (^)(NSString *base64, TDError *error))completion {
	[self tgSecretWithSecretChat:chatId completion:^(TDSecretChat *secret, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(TGBase64Encode(secret.keyHash), nil);
	}];
}

#pragma mark - self-destruct timer

- (void)autoDeleteTimeForChat:(int64_t)chatId
				   completion:(void (^)(NSInteger seconds, TDError *error))completion {
	[self tgSecretFetchChat:chatId completion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(error == nil ? chat.messageAutoDeleteTime : 0, error);
	}];
}

+ (NSArray *)autoDeleteLadder {
	NSArray *values = @[ @(0), @(1), @(2), @(5), @(10), @(30),
		@(60), @(3600), @(86400), @(604800) ];
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:values.count];
	for (NSNumber *value in values) {
		[out addObject:@{
			@"seconds" : value,
			@"title" : [self autoDeleteTitleForSeconds:[value integerValue]],
		}];
	}
	return out;
}

+ (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds {
	if (seconds <= 0)
		return TGStr_Profile_MessageLifetimeForever();
	if (seconds < 60) {
		return TGStr_MessageTimer_Seconds(seconds);
	}
	if (seconds < 3600) {
		NSInteger minutes = seconds / 60;
		return TGStr_MessageTimer_Minutes(minutes);
	}
	if (seconds < 86400) {
		NSInteger hours = seconds / 3600;
		return TGStr_MessageTimer_Hours(hours);
	}
	if (seconds < 604800) {
		NSInteger days = seconds / 86400;
		return TGStr_MessageTimer_Days(days);
	}
	NSInteger weeks = seconds / 604800;
	return TGStr_MessageTimer_Weeks(weeks);
}

- (void)defaultAutoDeleteTimeWithCompletion:(void (^)(NSInteger seconds, TDError *error))completion {
	[self sendFunction:[[TDGetDefaultMessageAutoDeleteTime alloc] init]
		typedCompletion:^(TDMessageAutoDeleteTime *autoDelete, TDError *error) {
			if (completion)
				completion(error == nil ? autoDelete.time : 0, error);
		}];
}

- (void)setDefaultAutoDeleteTime:(NSInteger)seconds completion:(void (^)(TDError *error))completion {
	TDMessageAutoDeleteTime *autoDelete = [[TDMessageAutoDeleteTime alloc] initWithTime:(int32_t)(seconds < 0 ? 0 : seconds)];
	[self sendFunction:[[TDSetDefaultMessageAutoDeleteTime alloc] initWithMessageAutoDeleteTime:autoDelete]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - sessions

- (void)setSession:(int64_t)sessionId canAcceptSecretChats:(BOOL)canAccept {
	[self sendFunction:[[TDToggleSessionCanAcceptSecretChats alloc] initWithSessionId:sessionId canAcceptSecretChats:canAccept]
		typedCompletion:nil];
}

#pragma mark - service messages

- (NSString *)secretServiceTextForMessage:(NSDictionary *)message {
	NSDictionary *msg = TGScDict(message);
	NSDictionary *content = TGScDict(msg[@"content"]);
	NSString *kind = TGScString(content[@"@type"]);

	int64_t senderId = 0;
	NSDictionary *sender = TGScDict(msg[@"sender_id"]);
	if (TDMessageSenderKindForTypeName(TGScString(sender[@"@type"])) == TDMessageSenderKindMessageSenderUser)
		senderId = [TGScNumber(sender[@"user_id"]) longLongValue];

	if (TDMessageContentKindForTypeName(kind) == TDMessageContentKindMessageScreenshotTaken) {
		NSString *who = [self nameForUserId:senderId];
		if ([msg[@"is_outgoing"] boolValue])
			return TGStr_Notification_SecretChatMessageScreenshotSelf();
		return TGStr_Notification_SecretChatMessageScreenshot(who.length ? who : TGStr_Premium_GiftedTitle_Someone());
	}

	if (TDMessageContentKindForTypeName(kind) == TDMessageContentKindMessageChatSetMessageAutoDeleteTime) {
		NSInteger seconds = [TGScNumber(content[@"message_auto_delete_time"]) integerValue];
		int64_t fromUser = [TGScNumber(content[@"from_user_id"]) longLongValue];
		NSString *duration = [[self class] autoDeleteTitleForSeconds:seconds];
		if ([msg[@"is_outgoing"] boolValue]) {
			if (seconds <= 0)
				return TGStr_Notification_MessageLifetimeRemovedOutgoing();
			return TGStr_Notification_MessageLifetimeChangedOutgoing(duration);
		}
		NSString *who = [self nameForUserId:fromUser != 0 ? fromUser : senderId];
		if (!who.length)
			who = TGStr_Premium_GiftedTitle_Someone();
		if (seconds <= 0)
			return TGStr_Notification_MessageLifetimeRemoved(who);
		return TGStr_Notification_MessageLifetimeChanged(who, duration);
	}

	return nil;
}

#pragma mark - account switch

- (void)resetSecretChatCachesForAccountSwitch {
	[TGSecretChatIds() removeAllObjects];
	[TGSecretChatUserIds() removeAllObjects];
}

@end
