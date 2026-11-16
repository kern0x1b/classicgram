#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatStore.h"
#import "TGClient+TDSenders.h"
#import "TGFlattenMessageContent.h"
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

static TDInputMessageReplyTo *TGMessageServiceReplyTo(int64_t replyToId, NSDictionary *options) {
	return TGMessagesReplyTo(replyToId, options[@"quoteText"], options[@"quoteEntities"],
		[options[@"quotePosition"] integerValue]);
}

static TDInputFile *TGMessageServiceLocalFile(NSString *path) {
	return [[TDInputFileLocal alloc] initWithPath:path];
}

static void TGMessageServiceSendContent(TDInputMessageContent *content, int64_t chatId, int64_t threadId,
	int64_t directMessagesTopicId, int64_t replyToId, NSDictionary *options,
	void (^completion)(TDMessage *_Nullable message, TDError *_Nullable error)) {
	[TGMessageService sendMessageWithChatId:chatId
									topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId)
									replyTo:TGMessageServiceReplyTo(replyToId, options)
									options:TGMsgSendOptions(options)
								replyMarkup:nil
					   inputMessageContent:content
								completion:completion];
}

static void TGMessageServiceParseCaption(NSString *caption,
	void (^completion)(TDFormattedText *_Nullable formatted, TDError *_Nullable error)) {
	if (!caption.length) {
		completion(TGMessagesPlainFormattedText(@""), nil);
		return;
	}
	[[TGClient shared] tdParseMarkdownWithText:TGMessagesPlainFormattedText(caption)
									completion:^(TDFormattedText *result, TDError *error) {
										if (error) {
											completion(nil, error);
											return;
										}
										if (!result.text.length) {
											completion(nil, TGMessageServiceUnknownError());
											return;
										}
										completion(result, nil);
									}];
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

+ (void)sendPhotoAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
				replyTo:(int64_t)replyToId
				caption:(NSString *)caption
				spoiler:(BOOL)spoiler
	selfDestructSeconds:(NSInteger)selfDestructSeconds
				options:(NSDictionary *)options
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDInputPhoto *photo = [[TDInputPhoto alloc] initWithPhoto:TGMessageServiceLocalFile(path)
														thumbnail:nil
															video:nil
											  addedStickerFileIds:@[]
															width:0
														   height:0];
		TDInputMessagePhoto *content = [[TDInputMessagePhoto alloc] initWithPhoto:photo
																		  caption:formatted
														showCaptionAboveMedia:NO
															 selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
																	   hasSpoiler:spoiler];
		TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
	});
}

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
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDInputVideo *video = [[TDInputVideo alloc] initWithVideo:TGMessageServiceLocalFile(path)
														thumbnail:nil
															cover:nil
												   startTimestamp:0
											  addedStickerFileIds:@[]
														 duration:(int32_t)duration
															width:(int32_t)width
														   height:(int32_t)height
												supportsStreaming:NO];
		TDInputMessageVideo *content = [[TDInputMessageVideo alloc] initWithVideo:video
																		  caption:formatted
													showCaptionAboveMedia:NO
														 selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
															   hasSpoiler:spoiler];
		TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
	});
}

+ (void)sendVideoNoteAtPath:(NSString *)path
					 toChat:(int64_t)chatId
					 thread:(int64_t)threadId
		directMessagesTopic:(int64_t)directMessagesTopicId
					replyTo:(int64_t)replyToId
				   duration:(NSInteger)duration
					   side:(NSInteger)side
					options:(NSDictionary *)options
				 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length || side <= 0) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TDInputVideoNote *videoNote = [[TDInputVideoNote alloc] initWithVideoNote:TGMessageServiceLocalFile(path)
																	thumbnail:nil
																	 duration:(int32_t)duration
																	   length:(int32_t)side];
	TDInputMessageVideoNote *content = [[TDInputMessageVideoNote alloc] initWithVideoNote:videoNote
																		 selfDestructType:nil];
	TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
}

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
				 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDInputAnimation *animation = [[TDInputAnimation alloc] initWithAnimation:TGMessageServiceLocalFile(path)
																		thumbnail:nil
															  addedStickerFileIds:@[]
																		 duration:(int32_t)duration
																			width:(int32_t)width
																		   height:(int32_t)height];
		TDInputMessageAnimation *content = [[TDInputMessageAnimation alloc] initWithAnimation:animation
																					  caption:formatted
																		showCaptionAboveMedia:NO
																				   hasSpoiler:NO];
		TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
	});
}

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
			 completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDInputAudio *audio = [[TDInputAudio alloc] initWithAudio:TGMessageServiceLocalFile(path)
											  albumCoverThumbnail:nil
														 duration:(int32_t)duration
															title:title ?: @""
														performer:performer ?: @""];
		TDInputMessageAudio *content = [[TDInputMessageAudio alloc] initWithAudio:audio caption:formatted];
		TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
	});
}

+ (void)sendDocumentAtPath:(NSString *)path
					toChat:(int64_t)chatId
					thread:(int64_t)threadId
	   directMessagesTopic:(int64_t)directMessagesTopicId
				   replyTo:(int64_t)replyToId
				   caption:(NSString *)caption
				   options:(NSDictionary *)options
				completion:(void (^)(TDMessage *_Nullable message, TDError *_Nullable error))completion {
	if (!path.length) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDInputDocument *document = [[TDInputDocument alloc] initWithDocument:TGMessageServiceLocalFile(path)
																	thumbnail:nil
												  disableContentTypeDetection:NO];
		TDInputMessageDocument *content = [[TDInputMessageDocument alloc] initWithDocument:document
																				   caption:formatted];
		TGMessageServiceSendContent(content, chatId, threadId, directMessagesTopicId, replyToId, options, completion);
	});
}

+ (void)sendPhotoAlbumAtPaths:(NSArray *)paths
					   toChat:(int64_t)chatId
					   thread:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
					  replyTo:(int64_t)replyToId
					  caption:(NSString *)caption
					  spoiler:(BOOL)spoiler
		  selfDestructSeconds:(NSInteger)selfDestructSeconds
					  options:(NSDictionary *)options
				   completion:(void (^)(TDMessages *_Nullable messages, TDError *_Nullable error))completion {
	if (!paths.count) {
		completion(nil, TGMessageServiceUnknownError());
		return;
	}
	for (id item in paths) {
		if (![item isKindOfClass:[NSString class]] || !((NSString *)item).length) {
			completion(nil, TGMessageServiceUnknownError());
			return;
		}
	}
	TGMessageServiceParseCaption(caption, ^(TDFormattedText *formatted, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		NSMutableArray<TDInputMessageContent *> *contents = [NSMutableArray array];
		for (NSString *path in paths) {
			TDInputPhoto *photo = [[TDInputPhoto alloc] initWithPhoto:TGMessageServiceLocalFile(path)
															thumbnail:nil
																video:nil
												  addedStickerFileIds:@[]
																width:0
															   height:0];
			TDFormattedText *itemCaption = contents.count == 0 ? formatted : TGMessagesPlainFormattedText(@"");
			[contents addObject:[[TDInputMessagePhoto alloc] initWithPhoto:photo
																   caption:itemCaption
													 showCaptionAboveMedia:NO
														  selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
																hasSpoiler:spoiler]];
		}
		NSMutableDictionary *albumOptions = options ? [options mutableCopy] : [NSMutableDictionary dictionary];
		if ([albumOptions[@"paidStarCount"] longLongValue] > 0)
			albumOptions[@"paidStarMessageCount"] = @(contents.count);
		[[TGClient shared] tdSendMessageAlbumWithChatId:chatId
												topicId:TGMessageServiceTopic(chatId, threadId, directMessagesTopicId)
												replyTo:TGMessageServiceReplyTo(replyToId, albumOptions)
												options:TGMsgSendOptions(albumOptions)
								   inputMessageContents:contents
											 completion:^(TDMessages *result, TDError *sendError) {
												 if (sendError) {
													 completion(nil, sendError);
													 return;
												 }
												 if (!result.messages.count) {
													 completion(nil, TGMessageServiceUnknownError());
													 return;
												 }
												 completion(result, nil);
											 }];
	});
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
