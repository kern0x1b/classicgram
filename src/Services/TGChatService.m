#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGFlattenChatManagement.h"
#import "TGAppSettingsBackground.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGSecretChatService.h"
#import "TGSecretChatDerivation.h"

static TDError *TGChatServiceUnknownError(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

@implementation TGChatService

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion {
	NSString *known = [[TGClient shared] cachedTitleForChatId:chatId];
	if (known.length > 0) {
		completion(known, nil);
		return;
	}
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (chat.title.length > 0)
			[[TGClient shared] setCachedTitle:chat.title forChatId:chatId];
		completion(chat.title, nil);
	}];
}

+ (void)currentSenderForChatId:(int64_t)chatId completion:(void (^)(int64_t senderId, BOOL isChat, TDError *_Nullable error))completion {
	if (!completion)
		return;
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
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

+ (void)setSendAsSenderId:(int64_t)senderId isChat:(BOOL)isChat forChatId:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion {
	TDMessageSender *sender = isChat
		? [[TDMessageSenderChat alloc] initWithChatId:senderId]
		: [[TDMessageSenderUser alloc] initWithUserId:senderId];
	[self setMessageSenderOkWithChatId:chatId messageSenderId:sender completion:^(__unused BOOL ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

+ (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^)(NSString *status, TDError *error))completion {
	[TGSecretChatService secretChatForChatId:chatId completion:^(TDSecretChat *secret, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		switch (TGSecretChatStatusForState(secret.state.kind, secret.isOutbound)) {
			case TGSecretChatStatusNone:
				completion(nil, nil);
				return;
			case TGSecretChatStatusRejected:
				completion(TGStr_DialogList_EncryptionRejected(), nil);
				return;
			case TGSecretChatStatusAwaitingEncryption: {
				NSString *name = [[TGClient shared] nameForUserId:secret.userId];
				completion(TGStr_DialogList_AwaitingEncryption(name.length ? name : TGStr_Notification_UnknownUserListLowercase()), nil);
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

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion {
	[self readAllChatMentionsWithChatId:chatId completion:^(__unused TDOk *mentions, TDError *mentionsError) {
		if (mentionsError != nil) {
			completion(mentionsError);
			return;
		}
		[self readAllChatReactionsWithChatId:chatId completion:^(__unused TDOk *reactions, TDError *reactionsError) {
			if (reactionsError != nil) {
				completion(reactionsError);
				return;
			}
			[self readAllChatPollVotesWithChatId:chatId completion:^(__unused TDOk *pollVotes, TDError *pollVotesError) {
				if (pollVotesError != nil) {
					completion(pollVotesError);
					return;
				}
				[self markChatAsRead:chatId completion:completion];
			}];
		}];
	}];
}

+ (void)supportChatWithCompletion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion {
	[self supportUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(0, nil, error);
			return;
		}
		NSString *title = [[NSString stringWithFormat:@"%@ %@", user.firstName, user.lastName]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		[TGContactsService privateChatWithUserId:user.identifier completion:^(TDChat *chat, TDError *chatError) {
			if (chatError != nil) {
				completion(0, nil, chatError);
				return;
			}
			completion(chat.identifier, title, nil);
		}];
	}];
}

+ (void)setChatBackground:(TDBackground *)background blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	BOOL isFill = TGASIsFillBackground(background);
	if (!isFill && !background.identifier) {
		completion(nil, TGChatServiceUnknownError());
		return;
	}
	TDInputBackgroundRemote *input = isFill ? nil : [[TDInputBackgroundRemote alloc] initWithBackgroundId:background.identifier];
	[self setChatBackgroundWithChatId:chatId background:input type:TGASTypeForBackground(background, blurred) onlyForSelf:onlyForSelf completion:completion];
}

+ (void)setChatBackgroundAtPath:(NSString *)path blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	if (path.length == 0) {
		completion(nil, TGChatServiceUnknownError());
		return;
	}
	TDInputBackgroundLocal *background = [[TDInputBackgroundLocal alloc] initWithBackground:[[TDInputFileLocal alloc] initWithPath:path]];
	[self setChatBackgroundWithChatId:chatId background:background type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:NO] onlyForSelf:onlyForSelf completion:completion];
}

@end
