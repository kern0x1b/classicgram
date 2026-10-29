#import "TGClient.h"

@class TDBotMenuButton;
@class TDError;
@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Bots)

#pragma mark - keyboards

- (NSArray *)inlineKeyboardRowsForMessage:(TDMessage *_Nullable)message;

- (NSDictionary *)replyKeyboardForMessage:(TDMessage *_Nullable)message;

- (void)shareUsers:(NSArray *)userIds
	 withBotButton:(NSInteger)buttonId
			inChat:(int64_t)chatId
		   message:(int64_t)messageId
		completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)shareChat:(int64_t)sharedChatId
	withBotButton:(NSInteger)buttonId
		   inChat:(int64_t)chatId
		  message:(int64_t)messageId
	   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - callback buttons

- (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				 completion:(void (^ _Nullable)(NSDictionary *_Nullable answer, TDError *_Nullable error))completion;

- (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				   password:(NSString * _Nullable)password
				 completion:(void (^ _Nullable)(NSDictionary *_Nullable answer, TDError *_Nullable error))completion;

#pragma mark - bot profile and commands

- (void)botInfoForUser:(int64_t)userId completion:(void (^ _Nullable)(NSDictionary *_Nullable info, TDError *_Nullable error))completion;

- (void)botCommandsForUser:(int64_t)userId completion:(void (^ _Nullable)(NSArray *_Nullable commands, TDError *_Nullable error))completion;

- (void)botCommandsForUser:(int64_t)userId
			matchingPrefix:(NSString *)prefix
				completion:(void (^ _Nullable)(NSArray *_Nullable commands, TDError *_Nullable error))completion;

- (void)menuButtonForBot:(int64_t)userId completion:(void (^ _Nullable)(TDBotMenuButton *_Nullable button, TDError *_Nullable error))completion;

- (void)botCommandsInGroup:(int64_t)chatId completion:(void (^ _Nullable)(NSArray *_Nullable bots, TDError *_Nullable error))completion;

#pragma mark - starting a bot

- (void)startBot:(int64_t)botUserId
		  inChat:(int64_t)chatId
	   parameter:(nullable NSString *)parameter
	  completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)botStartLinkInfo:(NSString *)link completion:(void (^ _Nullable)(NSDictionary *_Nullable info, TDError *_Nullable error))completion;

- (void)chatsAcceptingBots:(BOOL)channelsOnly
				completion:(void (^ _Nullable)(NSArray *chats))completion;

- (void)addBot:(int64_t)botUserId
			toChat:(int64_t)chatId
	administratorRights:(nullable NSDictionary *)rights
		 parameter:(nullable NSString *)parameter
		completion:(nullable void (^)(int64_t chatId, TDError *_Nullable error))completion;

- (void)openBotStartLink:(NSString *)link
			   completion:(void (^ _Nullable)(int64_t chatId, TDError *_Nullable error))completion;

- (void)resetBotStartLinksForAccountSwitch;

#pragma mark - write access

- (void)canBotSendMessages:(int64_t)botUserId completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)allowBotToSendMessages:(int64_t)botUserId completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - inline queries

- (void)inlineQueryToBot:(int64_t)botUserId
				  inChat:(int64_t)chatId
				   query:(NSString *)query
				  offset:(nullable NSString *)offset
			  completion:(void (^ _Nullable)(NSDictionary *_Nullable results, TDError *_Nullable error))completion;

- (void)sendInlineResult:(NSString *)resultId
				 queryId:(NSNumber *)queryId
				  toChat:(int64_t)chatId
				  thread:(int64_t)threadId
	 directMessagesTopic:(int64_t)directMessagesTopicId
			  savedTopic:(int64_t)savedTopicId
				 replyTo:(int64_t)replyToId
				 hideVia:(BOOL)hideVia;

- (void)recentInlineBotsWithCompletion:(void (^ _Nullable)(NSArray *_Nullable bots, TDError *_Nullable error))completion;

#pragma mark - discovery

- (void)similarBotsFor:(int64_t)botUserId
			completion:(void (^ _Nullable)(NSArray *_Nullable bots, NSInteger total, TDError *_Nullable error))completion;

- (void)openSimilarBot:(int64_t)openedBotUserId fromBot:(int64_t)botUserId;

#pragma mark - message decoration

- (void)viaBotForMessage:(NSDictionary *)message
			  completion:(void (^ _Nullable)(NSString *_Nullable username, TDError *_Nullable error))completion;

- (NSString *)botServiceTextForMessage:(NSDictionary *)message;

#pragma mark - verification granting

- (void)botVerificationParametersForBotUserId:(int64_t)botUserId
								   completion:(void (^ _Nullable)(NSDictionary *_Nullable parameters, TDError *_Nullable error))completion;

- (void)resolveBotVerificationTargetForUsername:(NSString *)username
									 completion:(void (^ _Nullable)(NSDictionary *_Nullable target, TDError *_Nullable error))completion;

- (void)grantBotVerification:(int64_t)botUserId
				  toTargetId:(int64_t)targetId
				  targetIsChat:(BOOL)targetIsChat
		   customDescription:(NSString *)customDescription
				  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)revokeBotVerification:(int64_t)botUserId
				fromTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
				   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
