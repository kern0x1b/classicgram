#import <Foundation/Foundation.h>

@class TDAvailableReactions;
@class TDAnimation;
@class TDError;
@class TDInlineQueryResultAnimation;
@class TDMessage;
@class TDMessageProperties;

NS_ASSUME_NONNULL_BEGIN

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

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
		  thread:(int64_t)threadId
		 options:(NSDictionary *_Nullable)options
	  completion:(void (^ _Nullable)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)markMessagesReadInChat:(int64_t)chatId messageIds:(NSArray *)messageIds;

@end

NS_ASSUME_NONNULL_END

#import "TGMessageService+Facade.h"
