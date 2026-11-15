#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatStore.h"
#import "TGClient+TDSenders.h"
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

+ (void)setChecklistTaskDoneWithChatId:(int64_t)chatId
							 messageId:(int64_t)messageId
								taskId:(int32_t)taskId
								  done:(BOOL)done
							completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	NSArray<NSNumber *> *markedAsDone = done ? @[ @(taskId) ] : @[];
	NSArray<NSNumber *> *markedAsNotDone = done ? @[] : @[ @(taskId) ];
	[[TGClient shared] tdMarkChecklistTasksAsDoneWithChatId:chatId
												  messageId:messageId
										markedAsDoneTaskIds:markedAsDone
									 markedAsNotDoneTaskIds:markedAsNotDone
												 completion:completion];
}

+ (void)addChecklistTaskWithChatId:(int64_t)chatId
						 messageId:(int64_t)messageId
							taskId:(int32_t)taskId
							  text:(NSString *)text
						completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	TDInputChecklistTask *task = [[TDInputChecklistTask alloc] initWithIdentifier:taskId text:TGMessagesPlainFormattedText(text)];
	[[TGClient shared] tdAddChecklistTasksWithChatId:chatId
										   messageId:messageId
											   tasks:@[ task ]
										  completion:completion];
}

+ (void)resendMessagesWithChatId:(int64_t)chatId
					  messageIds:(NSArray *)messageIds
					   dropQuote:(BOOL)dropQuote
				   paidStarCount:(int64_t)paidStarCount
					  completion:(void (^)(TDMessages *_Nullable messages, TDError *_Nullable error))completion {
	if (!messageIds.count) {
		completion(nil, nil);
		return;
	}
	TDInputTextQuote *quote = dropQuote
		? [[TDInputTextQuote alloc] initWithText:TGMessagesPlainFormattedText(@"") position:0]
		: nil;
	[[TGClient shared] tdResendMessagesWithChatId:chatId
									   messageIds:messageIds
											quote:quote
							 paidMessageStarCount:paidStarCount
									   completion:completion];
}

+ (void)replaceChecklistTasksWithChatId:(int64_t)chatId
							  messageId:(int64_t)messageId
								  tasks:(NSArray *)tasks
								  title:(NSString *)title
						   othersCanAdd:(BOOL)othersCanAdd
						  othersCanMark:(BOOL)othersCanMark
							 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	NSArray<TDInputChecklistTask *> *inputTasks = TGMessagesInputChecklistTasks(tasks);
	if (!inputTasks) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TDInputChecklist *checklist = [[TDInputChecklist alloc] initWithTitle:TGMessagesPlainFormattedText(title)
																	tasks:inputTasks
														othersCanAddTasks:othersCanAdd
												 othersCanMarkTasksAsDone:othersCanMark];
	[[TGClient shared] tdEditMessageChecklistWithChatId:chatId
											  messageId:messageId
											replyMarkup:nil
											  checklist:checklist
											 completion:completion];
}

@end
