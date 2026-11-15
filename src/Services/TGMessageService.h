#import <Foundation/Foundation.h>

@class TDAvailableReactions;
@class TDAnimation;
@class TDError;
@class TDFoundChatMessages;
@class TDFoundMessages;
@class TDInlineQueryResultAnimation;
@class TDMessage;
@class TDMessageProperties;
@class TDMessages;

@interface TGMessageService : NSObject

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
	  clearDraft:(BOOL)clearDraft
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)messageMenuWithChatId:(int64_t)chatId
					messageId:(int64_t)messageId
				   completion:(void (^)(TDMessageProperties *_Nullable properties, TDMessage *_Nullable message, TDAvailableReactions *_Nullable reactions, TDError *_Nullable error))completion;

+ (void)sendAnimation:(TDAnimation *)animation
			   toChat:(int64_t)chatId
			   thread:(int64_t)threadId
  directMessagesTopic:(int64_t)directMessagesTopicId
			  replyTo:(int64_t)replyToId
			  options:(NSDictionary *)options
		   completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendInlineResult:(TDInlineQueryResultAnimation *)result
				 queryId:(int64_t)queryId
				  toChat:(int64_t)chatId
				  thread:(int64_t)threadId
	 directMessagesTopic:(int64_t)directMessagesTopicId
				 replyTo:(int64_t)replyToId
				 options:(NSDictionary *)options
			  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)pinnedMessagesWithChatId:(int64_t)chatId
						threadId:(int64_t)threadId
					savedTopicId:(int64_t)savedTopicId
					  completion:(void (^)(TDFoundChatMessages *_Nullable found, TDError *_Nullable error))completion;

+ (void)unpinAllMessagesInSavedTopicWithTopicId:(int64_t)topicId
									 completion:(void (^)(TDError *_Nullable error))completion;

+ (void)sendPollWithQuestion:(NSString *)question
					 options:(NSArray *)options
				   anonymous:(BOOL)anonymous
			 multipleAnswers:(BOOL)multipleAnswers
		   quizCorrectOption:(NSInteger)quizCorrectOption
			 quizExplanation:(NSString *)quizExplanation
					  toChat:(int64_t)chatId
					  thread:(int64_t)threadId
		 directMessagesTopic:(int64_t)directMessagesTopicId
					 replyTo:(int64_t)replyToId
				 sendOptions:(NSDictionary *)sendOptions
				  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)addPollOptionText:(NSString *)text
				inMessage:(int64_t)messageId
					 chat:(int64_t)chatId
			   completion:(void (^)(TDError *_Nullable error))completion;

+ (void)markMessagesReadWithChatId:(int64_t)chatId
						messageIds:(NSArray<NSNumber *> *)messageIds
							source:(NSString *_Nullable)source;

+ (void)searchChatMessagesWithChatId:(int64_t)chatId
							   query:(NSString *)query
							threadId:(int64_t)threadId
				 directMessagesTopic:(int64_t)directMessagesTopicId
						  savedTopic:(int64_t)savedTopicId
					   fromMessageId:(int64_t)fromMessageId
							   limit:(int32_t)limit
						  completion:(void (^)(TDFoundChatMessages *_Nullable found, TDError *_Nullable error))completion;

+ (void)searchSecretChatMessagesWithChatId:(int64_t)chatId
									 query:(NSString *)query
									offset:(NSString *)offset
									 limit:(int32_t)limit
								completion:(void (^)(TDFoundMessages *_Nullable found, TDError *_Nullable error))completion;

+ (void)sendChatAction:(NSString *)action toChat:(int64_t)chatId thread:(int64_t)threadId;

+ (void)sendStickerWithFileId:(long long)fileId
					   toChat:(int64_t)chatId
					   thread:(int64_t)threadId
					  replyTo:(int64_t)replyToId
					  options:(NSDictionary *)options
				   completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendVoiceAtPath:(NSString *)path
			   duration:(NSInteger)seconds
			   waveform:(NSData *)waveform
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)resendMessagesWithChatId:(int64_t)chatId
					  messageIds:(NSArray<NSNumber *> *)messageIds
						dropQuote:(BOOL)dropQuote
					paidStarCount:(int64_t)paidStarCount
					   completion:(void (^)(TDMessages *_Nullable messages, TDError *_Nullable error))completion;

@end

#import "TGMessageService+Facade.h"
