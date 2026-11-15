#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGChatService.h"
#import "TGAppSettingsBackground.h"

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

+ (void)setChatBackground:(TDBackground *)background blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	BOOL isFill = TGASIsFillBackground(background);
	if (!isFill && !background.identifier) {
		completion(nil, [[TDError alloc] initWithCode:400 message:@"the background has no id"]);
		return;
	}
	TDInputBackgroundRemote *input = isFill ? nil : [[TDInputBackgroundRemote alloc] initWithBackgroundId:background.identifier];
	[self setChatBackgroundWithChatId:chatId background:input type:TGASTypeForBackground(background, blurred) onlyForSelf:onlyForSelf completion:completion];
}

+ (void)setChatBackgroundAtPath:(NSString *)path blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	if (path.length == 0) {
		completion(nil, [[TDError alloc] initWithCode:400 message:@"the background file path is empty"]);
		return;
	}
	TDInputBackgroundLocal *background = [[TDInputBackgroundLocal alloc] initWithBackground:[[TDInputFileLocal alloc] initWithPath:path]];
	[self setChatBackgroundWithChatId:chatId background:background type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:NO] onlyForSelf:onlyForSelf completion:completion];
}

@end
