#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TGClient+TDSenders.h"
#import "TGFlattenMessages.h"
#import "TGMessageService.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TGStickerDerivation.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"

static TDError *TGMessageServiceUnknownError(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

static TDMessageTopic *TGMessageServiceTopic(int64_t chatId, int64_t threadId, int64_t directMessagesTopicId, int64_t savedTopicId) {
	BOOL isForum = [[TGClient shared] isForumChat:[[TGClient shared] chatForId:chatId]];
	return TGTopicMessageTopic(threadId, directMessagesTopicId, savedTopicId, isForum);
}

@implementation TGMessageService

+ (void)sendText:(NSString *)text
		  toChat:(int64_t)chatId
	  clearDraft:(BOOL)clearDraft
	  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, 0, 0, 0)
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
						topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId, 0)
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
										 topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId, 0)
										 replyTo:TGMessagesReplyTo(replyToId, nil, nil, 0)
										 options:TGMsgSendOptions(options)
										 queryId:queryId
										resultId:result.identifier
									  hideViaBot:YES
									  completion:completion];
}

+ (void)pinnedMessagesWithChatId:(int64_t)chatId
						threadId:(int64_t)threadId
					savedTopicId:(int64_t)savedTopicId
					  completion:(void (^)(TDFoundChatMessages *_Nullable found, TDError *_Nullable error))completion {
	[[TGClient shared] tdSearchChatMessagesWithChatId:chatId
											  topicId:TGMessageServiceTopic(chatId, threadId, 0, savedTopicId)
												query:@""
											 senderId:nil
										fromMessageId:0
											   offset:0
												limit:100
											   filter:[[TDSearchMessagesFilterPinned alloc] init]
										   completion:^(TDFoundChatMessages *found, TDError *error) {
		if (!found && !error) {
			completion(nil, TGMessageServiceUnknownError());
			return;
		}
		completion(found, error);
	}];
}

+ (void)unpinAllMessagesInSavedTopicWithTopicId:(int64_t)topicId
									 completion:(void (^)(TDError *_Nullable error))completion {
	int64_t chatId = [[TGClient shared] savedMessagesChatId];
	[self pinnedMessagesWithChatId:chatId
						  threadId:0
					  savedTopicId:topicId
						completion:^(TDFoundChatMessages *found, TDError *error) {
		if (error) {
			completion(error);
			return;
		}
		dispatch_group_t group = dispatch_group_create();
		__block TDError *firstError = nil;
		for (TDMessage *message in found.messages) {
			if (!message.identifier)
				continue;
			dispatch_group_enter(group);
			[self unpinChatMessageWithChatId:chatId
								   messageId:message.identifier
								  completion:^(__unused TDOk *ok, TDError *unpinError) {
				if (unpinError)
					firstError = firstError ?: unpinError;
				dispatch_group_leave(group);
			}];
		}
		dispatch_group_notify(group, dispatch_get_main_queue(), ^{
			completion(firstError);
		});
	}];
}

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
				  completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!question.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	NSMutableArray<TDInputPollOption *> *pollOptions = [NSMutableArray array];
	for (id item in options) {
		NSString *option = [item isKindOfClass:[NSString class]] ? item : nil;
		if (!option.length)
			continue;
		[pollOptions addObject:[[TDInputPollOption alloc] initWithText:TGMessagesPlainFormattedText(option) media:nil]];
	}
	if (pollOptions.count < 2) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}

	BOOL isQuiz = quizCorrectOption >= 0 && quizCorrectOption < (NSInteger)pollOptions.count;
	NSString *explanation = [quizExplanation isKindOfClass:[NSString class]] ? quizExplanation : @"";
	if (explanation.length > 200)
		explanation = TGSafeSubstringToIndex(explanation, 200);
	TDInputPollType *type = isQuiz
		? [[TDInputPollTypeQuiz alloc] initWithCorrectOptionIds:@[ @(quizCorrectOption) ]
													explanation:TGMessagesPlainFormattedText(explanation)
											   explanationMedia:nil]
		: [[TDInputPollTypeRegular alloc] initWithAllowAddingOptions:NO];

	TDInputMessagePoll *poll = [[TDInputMessagePoll alloc] initWithQuestion:TGMessagesPlainFormattedText(question)
																	options:pollOptions
														   descriptionValue:nil
																	  media:nil
																isAnonymous:anonymous
													  allowsMultipleAnswers:(!isQuiz && multipleAnswers)
															 allowsRevoting:!isQuiz
																membersOnly:NO
															   countryCodes:@[]
															 shuffleOptions:NO
													 hideResultsUntilCloses:NO
																	   type:type
																 openPeriod:0
																  closeDate:0
																   isClosed:NO];
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId, 0)
						replyTo:TGMessagesReplyTo(replyToId, sendOptions[@"quoteText"],
									sendOptions[@"quoteEntities"],
									[sendOptions[@"quotePosition"] integerValue])
						options:TGMsgSendOptions(sendOptions)
					replyMarkup:nil
		   inputMessageContent:poll
					completion:completion];
}

+ (void)addPollOptionText:(NSString *)text
				inMessage:(int64_t)messageId
					 chat:(int64_t)chatId
			   completion:(void (^)(TDError *_Nullable error))completion {
	TDInputPollOption *option = [[TDInputPollOption alloc] initWithText:TGMessagesPlainFormattedText(text) media:nil];
	[[TGClient shared] tdAddPollOptionWithChatId:chatId
									   messageId:messageId
										  option:option
									  completion:^(__unused TDOk *ok, TDError *error) {
										  completion(error);
									  }];
}

+ (void)markMessagesReadWithChatId:(int64_t)chatId
						messageIds:(NSArray<NSNumber *> *)messageIds
							source:(NSString *_Nullable)source {
	if (!messageIds.count)
		return;
	[[TGClient shared] tdViewMessagesWithChatId:chatId
									 messageIds:messageIds
										 source:source ? TGMessagesReadSource(source) : nil
									  forceRead:YES
									 completion:nil];
}

+ (void)searchChatMessagesWithChatId:(int64_t)chatId
							   query:(NSString *)query
							threadId:(int64_t)threadId
				 directMessagesTopic:(int64_t)directMessagesTopicId
						  savedTopic:(int64_t)savedTopicId
					   fromMessageId:(int64_t)fromMessageId
							   limit:(int32_t)limit
						  completion:(void (^)(TDFoundChatMessages *_Nullable found, TDError *_Nullable error))completion {
	[[TGClient shared] tdSearchChatMessagesWithChatId:chatId
											  topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId, savedTopicId)
												query:query
											 senderId:nil
										fromMessageId:fromMessageId
											   offset:0
												limit:limit
											   filter:nil
										   completion:^(TDFoundChatMessages *found, TDError *error) {
		if (!found && !error) {
			completion(nil, TGMessageServiceUnknownError());
			return;
		}
		completion(found, error);
	}];
}

+ (void)searchSecretChatMessagesWithChatId:(int64_t)chatId
									 query:(NSString *)query
									offset:(NSString *)offset
									 limit:(int32_t)limit
								completion:(void (^)(TDFoundMessages *_Nullable found, TDError *_Nullable error))completion {
	[[TGClient shared] tdSearchSecretMessagesWithChatId:chatId
												  query:query
												 offset:offset
												  limit:limit
												 filter:nil
											 completion:^(TDFoundMessages *found, TDError *error) {
		if (!found && !error) {
			completion(nil, TGMessageServiceUnknownError());
			return;
		}
		completion(found, error);
	}];
}

+ (void)sendChatAction:(NSString *)action toChat:(int64_t)chatId thread:(int64_t)threadId {
	TDChatAction *type = TGMessagesChatAction(action);
	if (!type)
		return;
	[[TGClient shared] tdSendChatActionWithChatId:chatId
										  topicId:TGMessageServiceTopic(chatId, threadId, 0, 0)
							 businessConnectionId:@""
										   action:type
									   completion:nil];
}

+ (void)sendStickerWithFileId:(long long)fileId
					   toChat:(int64_t)chatId
					   thread:(int64_t)threadId
					  replyTo:(int64_t)replyToId
					  options:(NSDictionary *)options
				   completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	TDInputSticker *sticker = [[TDInputSticker alloc] initWithSticker:[[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId]
															thumbnail:nil
																width:0
															   height:0];
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, threadId, 0, 0)
						replyTo:TGMessagesReplyTo(replyToId, nil, nil, 0)
						options:TGMsgSendOptions(options)
					replyMarkup:nil
		   inputMessageContent:[[TDInputMessageSticker alloc] initWithSticker:sticker emoji:@""]
					completion:completion];
}

+ (void)sendVoiceAtPath:(NSString *)path
			   duration:(NSInteger)seconds
			   waveform:(NSData *)waveform
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TDInputVoiceNote *voiceNote = [[TDInputVoiceNote alloc] initWithVoiceNote:[[TDInputFileLocal alloc] initWithPath:path]
																	 duration:(int32_t)seconds
																	 waveform:waveform];
	[self sendMessageWithChatId:chatId
						topicId:TGMessageServiceTopic(chatId, threadId, 0, 0)
						replyTo:nil
						options:TGMsgSendOptions(options)
					replyMarkup:nil
		   inputMessageContent:[[TDInputMessageVoiceNote alloc] initWithVoiceNote:voiceNote
																		  caption:nil
																 selfDestructType:nil]
					completion:completion];
}

+ (void)resendMessagesWithChatId:(int64_t)chatId
					  messageIds:(NSArray<NSNumber *> *)messageIds
						dropQuote:(BOOL)dropQuote
					paidStarCount:(int64_t)paidStarCount
					   completion:(void (^)(TDMessages *_Nullable messages, TDError *_Nullable error))completion {
	TDInputTextQuote *quote = dropQuote
		? [[TDInputTextQuote alloc] initWithText:TGMessagesPlainFormattedText(@"") position:0]
		: nil;
	[[TGClient shared] tdResendMessagesWithChatId:chatId
									   messageIds:messageIds
											quote:quote
							 paidMessageStarCount:paidStarCount
									   completion:^(TDMessages *result, TDError *error) {
		if (!result && !error) {
			completion(nil, TGMessageServiceUnknownError());
			return;
		}
		completion(result, error);
	}];
}

@end
