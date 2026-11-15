#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatStore.h"
#import "TGFlattenMessages.h"
#import "TGMessageService.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TGStickerDerivation.h"
#import "TGStrings.h"

static TDError *TGMessageServiceUnknownError(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

static TDMessageTopic *TGMessageServiceTopic(int64_t chatId, int64_t threadId, int64_t directMessagesTopicId) {
	BOOL isForum = [[TGClient shared] isForumChat:[[TGClient shared] chatForId:chatId]];
	return TGTopicMessageTopic(threadId, directMessagesTopicId, 0, isForum);
}

@implementation TGMessageService

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
	  clearDraft:(BOOL)clearDraft
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, 0, 0)
						replyTo:TGMessagesReplyTo(0, nil, nil, 0)
						options:TGMsgSendOptions(nil)
					replyMarkup:nil
		   inputMessageContent:TGMessagesTextContent(text, nil, clearDraft)
					completion:completion];
}

+ (void)messageMenuWithChatId:(int64_t)chatId
					messageId:(int64_t)messageId
				   completion:(void (^)(TDMessageProperties *_Nullable properties, TDMessage *_Nullable message, TDAvailableReactions *_Nullable reactions, TDError *_Nullable error))completion {
	[self messagePropertiesWithChatId:chatId
							messageId:messageId
						   completion:^(TDMessageProperties *properties, TDError *propertiesError) {
							   if (propertiesError) {
								   completion(nil, nil, nil, propertiesError);
								   return;
							   }
							   [self messageWithChatId:chatId
											 messageId:messageId
											completion:^(TDMessage *message, TDError *messageError) {
												if (messageError) {
													completion(nil, nil, nil, messageError);
													return;
												}
												[self availableReactionsWithChatId:chatId
																		 messageId:messageId
																		completion:^(TDAvailableReactions *reactions, TDError *reactionsError) {
																			completion(properties, message, reactions, reactionsError);
																		}];
											}];
						   }];
}

+ (void)sendAnimation:(TDAnimation *)animation
			   toChat:(int64_t)chatId
			   thread:(int64_t)threadId
  directMessagesTopic:(int64_t)directMessagesTopicId
			  replyTo:(int64_t)replyToId
			  options:(NSDictionary *)options
		   completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	long long fileId = animation.animation.identifier;
	if (fileId <= 0) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TDInputAnimation *input = [[TDInputAnimation alloc] initWithAnimation:TGInputFileWithId(fileId)
																thumbnail:nil
													  addedStickerFileIds:@[]
																 duration:animation.duration
																	width:animation.width
																   height:animation.height];
	TDInputMessageAnimation *content = [[TDInputMessageAnimation alloc] initWithAnimation:input
																				  caption:TGMessagesPlainFormattedText(@"")
																	showCaptionAboveMedia:NO
																			   hasSpoiler:NO];
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId)
						replyTo:TGMessagesReplyTo(replyToId, nil, nil, 0)
						options:TGMsgSendOptions(options)
					replyMarkup:nil
		   inputMessageContent:content
					completion:completion];
}

+ (void)sendInlineResult:(TDInlineQueryResultAnimation *)result
				 queryId:(int64_t)queryId
				  toChat:(int64_t)chatId
				  thread:(int64_t)threadId
	 directMessagesTopic:(int64_t)directMessagesTopicId
				 replyTo:(int64_t)replyToId
				 options:(NSDictionary *)options
			  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (queryId == 0 || result.identifier.length == 0) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	[self sendInlineQueryResultMessageWithChatId:chatId
										 topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId)
										 replyTo:TGMessagesReplyTo(replyToId, nil, nil, 0)
										 options:TGMsgSendOptions(options)
										 queryId:queryId
										resultId:result.identifier
									  hideViaBot:YES
									  completion:completion];
}

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
		  thread:(int64_t)threadId
		 options:(NSDictionary *)options
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, threadId, 0)
						replyTo:TGMessagesReplyTo(0, nil, nil, 0)
						options:TGMsgSendOptions(options)
					replyMarkup:nil
		   inputMessageContent:TGMessagesTextContent(text, nil, YES)
					completion:completion];
}

+ (void)markMessagesReadInChat:(int64_t)chatId messageIds:(NSArray *)messageIds {
	if (!messageIds.count)
		return;
	[self viewMessagesWithChatId:chatId
					  messageIds:messageIds
						  source:[[TDMessageSourceChatHistory alloc] init]];
}

@end
