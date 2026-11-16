#import "TDLib.h"
#import "TGChatService.h"
#import "TGClient.h"
#import "TGClient+SecretChats.h"
#import "TGSecretChatDerivation.h"
#import "TGSecretChatService.h"

@implementation TGSecretChatService

+ (void)createSecretChatWithUser:(int64_t)userId completion:(void (^)(TDChat *chat, TDSecretChat *secret, TDError *error))completion {
	[self createNewSecretChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		[[TGClient shared] rememberSecretChatType:chat.type chatId:chat.identifier];
		[self secretChatWithKnownStateForSecretId:TGSecretChatSecretIdForType(chat.type) completion:^(TDSecretChat *secret, TDError *secretError) {
			if (secretError != nil) {
				completion(nil, nil, secretError);
				return;
			}
			completion(chat, secret, nil);
		}];
	}];
}

+ (void)secretChatForChatId:(int64_t)chatId completion:(void (^)(TDSecretChat *secret, TDError *error))completion {
	NSNumber *known = [[TGClient shared] knownSecretChatIdForChat:chatId];
	if (known != nil) {
		[self secretChatWithKnownStateForSecretId:known.intValue completion:completion];
		return;
	}
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self secretChatWithKnownStateForSecretId:TGSecretChatSecretIdForType(chat.type) completion:completion];
	}];
}

+ (void)chatWithChatId:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[[TGClient shared] rememberSecretChatType:chat.type chatId:chatId];
		completion(chat, nil);
	}];
}

+ (void)openSecretChatWithSecretChatId:(int32_t)secretChatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[self createSecretChatWithSecretChatId:secretChatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[[TGClient shared] rememberSecretChatType:chat.type chatId:chat.identifier];
		completion(chat, nil);
	}];
}

+ (void)closeSecretChatForChatId:(int64_t)chatId deleteHistory:(BOOL)deleteHistory completion:(void (^)(TDError *error))completion {
	void (^closeSecret)(int32_t) = ^(int32_t secretId) {
		if (secretId == 0) {
			completion(TGSecretChatFailure());
			return;
		}
		[self closeSecretChatWithSecretChatId:secretId completion:^(__unused TDOk *ok, TDError *closeError) {
			if (closeError != nil || !deleteHistory) {
				completion(closeError);
				return;
			}
			[self deleteChatHistoryWithChatId:chatId completion:^(__unused TDOk *ok, TDError *historyError) {
				completion(historyError);
			}];
		}];
	};
	NSNumber *known = [[TGClient shared] knownSecretChatIdForChat:chatId];
	if (known.intValue != 0) {
		closeSecret(known.intValue);
		return;
	}
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(error);
			return;
		}
		closeSecret(TGSecretChatSecretIdForType(chat.type));
	}];
}

+ (void)secretChatWithKnownStateForSecretId:(int32_t)secretId completion:(void (^)(TDSecretChat *secret, TDError *error))completion {
	if (secretId == 0) {
		completion(nil, TGSecretChatFailure());
		return;
	}
	[self secretChatWithSecretChatId:secretId completion:^(TDSecretChat *secret, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (secret == nil || secret.state == nil || secret.state.kind == TDSecretChatStateKindUnknown) {
			completion(nil, TGSecretChatFailure());
			return;
		}
		completion(secret, nil);
	}];
}

@end
