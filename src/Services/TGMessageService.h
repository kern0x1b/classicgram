#import <Foundation/Foundation.h>

@class TDAvailableReactions;
@class TGMessagePresentation;
@class TDAnimation;
@class TDError;
@class TDFoundChatMessages;
@class TDFoundMessages;
@class TDInlineQueryResultAnimation;
@class TDMessage;
@class TDMessageProperties;
@class TDMessages;
@class TDOk;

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

+ (void)sendPhotoAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
				replyTo:(int64_t)replyToId
				caption:(NSString *)caption
				spoiler:(BOOL)spoiler
	selfDestructSeconds:(NSInteger)selfDestructSeconds
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendVideoAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
				replyTo:(int64_t)replyToId
				caption:(NSString *)caption
			   duration:(NSInteger)duration
				  width:(NSInteger)width
				 height:(NSInteger)height
				spoiler:(BOOL)spoiler
	selfDestructSeconds:(NSInteger)selfDestructSeconds
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendVideoNoteAtPath:(NSString *)path
					 toChat:(int64_t)chatId
					 thread:(int64_t)threadId
		directMessagesTopic:(int64_t)directMessagesTopicId
					replyTo:(int64_t)replyToId
				   duration:(NSInteger)duration
					   side:(NSInteger)side
					options:(NSDictionary *)options
				 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendAnimationAtPath:(NSString *)path
					 toChat:(int64_t)chatId
					 thread:(int64_t)threadId
		directMessagesTopic:(int64_t)directMessagesTopicId
					replyTo:(int64_t)replyToId
					caption:(NSString *)caption
				   duration:(NSInteger)duration
					  width:(NSInteger)width
					 height:(NSInteger)height
					options:(NSDictionary *)options
				 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendAudioAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
				replyTo:(int64_t)replyToId
				  title:(NSString *)title
			  performer:(NSString *)performer
			   duration:(NSInteger)duration
				caption:(NSString *)caption
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendDocumentAtPath:(NSString *)path
					toChat:(int64_t)chatId
					thread:(int64_t)threadId
	   directMessagesTopic:(int64_t)directMessagesTopicId
				   replyTo:(int64_t)replyToId
				   caption:(NSString *)caption
				   options:(NSDictionary *)options
				completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendPhotoAlbumAtPaths:(NSArray *)paths
					   toChat:(int64_t)chatId
					   thread:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
					  replyTo:(int64_t)replyToId
					  caption:(NSString *)caption
					  spoiler:(BOOL)spoiler
		  selfDestructSeconds:(NSInteger)selfDestructSeconds
					  options:(NSDictionary *)options
				   completion:(void (^)(TDMessages *_Nullable messages, TDError *_Nullable error))completion;

+ (void)setChecklistTaskDoneWithChatId:(int64_t)chatId
							 messageId:(int64_t)messageId
								taskId:(int32_t)taskId
								  done:(BOOL)done
							completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

+ (void)addChecklistTaskWithChatId:(int64_t)chatId
						 messageId:(int64_t)messageId
							taskId:(int32_t)taskId
							  text:(NSString *)text
						completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

+ (void)replaceChecklistTasksWithChatId:(int64_t)chatId
							  messageId:(int64_t)messageId
								  tasks:(NSArray *)tasks
								  title:(NSString *)title
						   othersCanAdd:(BOOL)othersCanAdd
						  othersCanMark:(BOOL)othersCanMark
							 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
		  thread:(int64_t)threadId
		 options:(NSDictionary *_Nullable)options
	  completion:(void (^ _Nullable)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

+ (void)markMessagesReadInChat:(int64_t)chatId messageIds:(NSArray *)messageIds;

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

+ (NSString *)placeholderTextForContentKind:(NSString *)kind;

+ (nullable TGMessagePresentation *)presentationOfMessage:(nullable TDMessage *)message;
+ (NSArray<TGMessagePresentation *> *)presentationsOfMessages:(NSArray<TDMessage *> *)messages;

@end

NS_ASSUME_NONNULL_END

#import "TGMessageService+Facade.h"
