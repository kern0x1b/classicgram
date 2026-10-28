#import "TGClient+Private.h"
#import "TGMessageReply.h"
#import "TGClient+Gifs.h"
#import "TGClient+Stickers.h"
#import "TGFlattenMessages.h"
#import "TGGifEntry.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"

static BOOL TGGifChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

@implementation TGClient (Gifs)

#pragma mark - the saved list

- (void)savedGifsWithCompletion:(void (^)(NSArray *))completion {
	[self sendFunction:[[TDGetSavedAnimations alloc] init]
		typedCompletion:^(TDAnimations *answer, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDAnimation *animation in answer.animations) {
				if (animation.animation)
					[out addObject:[[TGGifEntry alloc] initWithAnimation:animation queryId:0 resultId:nil]];
			}
			completion(out);
		}];
}

- (void)saveGifWithFileId:(long long)fileId completion:(void (^)(BOOL))completion {
	if (fileId <= 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self sendFunction:[[TDAddSavedAnimation alloc] initWithAnimation:[[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId]]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion(!error);
		}];
}

- (void)unsaveGifWithFileId:(long long)fileId completion:(void (^)(BOOL))completion {
	if (fileId <= 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self sendFunction:[[TDRemoveSavedAnimation alloc] initWithAnimation:[[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId]]
		typedCompletion:^(TDOk *answer, TDError *error) {
			if (completion)
				completion(!error);
		}];
}

#pragma mark - trending and search

static int64_t TGGifCachedSearchBotId = 0;

- (void)resetGifSearchBotCacheForAccountSwitch {
	TGGifCachedSearchBotId = 0;
}

- (void)gif_searchBotWithCompletion:(void (^)(int64_t botUserId))completion {
	if (TGGifCachedSearchBotId != 0) {
		if (completion)
			completion(TGGifCachedSearchBotId);
		return;
	}
	[self sendFunction:[[TDGetOption alloc] initWithName:@"animation_search_bot_username"]
		typedCompletion:^(TDOptionValue *option, TDError *error) {
			NSString *username = [option isKindOfClass:TDOptionValueString.class]
				? ((TDOptionValueString *)option).value
				: nil;
			if (!username.length) {
				if (completion)
					completion(0);
				return;
			}
			[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:username]
				typedCompletion:^(TDChat *chat, TDError *chatError) {
					if (chatError) {
						if (completion)
							completion(0);
						return;
					}
					int64_t userId = [chat.type isKindOfClass:TDChatTypePrivate.class]
						? ((TDChatTypePrivate *)chat.type).userId
						: 0;
					if (userId == 0)
						userId = chat.identifier;
					if (userId > 0)
						TGGifCachedSearchBotId = userId;
					if (completion)
						completion(userId);
				}];
		}];
}

- (void)searchGifs:(NSString *)query
			offset:(NSString *)offset
		completion:(void (^)(NSArray *, NSString *))completion {
	[self gif_searchBotWithCompletion:^(int64_t botUserId) {
		if (botUserId == 0) {
			if (completion)
				completion(nil, @"");
			return;
		}
		[self sendFunction:[[TDGetInlineQueryResults alloc] initWithBotUserId:botUserId
																	   chatId:0
																 userLocation:nil
																		query:query ?: @""
																	   offset:offset ?: @""]
			typedCompletion:^(TDInlineQueryResults *answer, TDError *error) {
				if (!completion)
					return;
				if (error) {
					completion(nil, @"");
					return;
				}
				NSMutableArray *out = [NSMutableArray array];
				for (TDInlineQueryResult *item in answer.results) {
					if (![item isKindOfClass:TDInlineQueryResultAnimation.class])
						continue;
					TDInlineQueryResultAnimation *result = (TDInlineQueryResultAnimation *)item;
					if (!result.animation.animation)
						continue;
					[out addObject:[[TGGifEntry alloc] initWithAnimation:result.animation
																 queryId:answer.inlineQueryId
																resultId:result.identifier]];
				}
				completion(out, answer.nextOffset ?: @"");
			}];
	}];
}

- (void)trendingGifsWithCompletion:(void (^)(NSArray *, NSString *))completion {
	[self searchGifs:@"" offset:nil completion:completion];
}

- (void)gifSearchCategoriesWithCompletion:(void (^)(NSArray *))completion {
	[self emojiCategoriesForStickers:NO completion:completion];
}

#pragma mark - sending

- (void)sendGif:(TGGifEntry *)gif
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				options:(NSDictionary *)options {
	if (!gif)
		return;

	TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, 0, TGGifChatIsForum(self, chatId));
	TDInputMessageReplyTo *replyTo = TGMessagesReplyTo(replyToId, nil, nil, 0);
	TDMessageSendOptions *sendOptions = TGMsgSendOptions(options);
	if (gif.resultId.length > 0 && gif.queryId != 0) {
		[self sendFunction:[[TDSendInlineQueryResultMessage alloc] initWithChatId:chatId
																		  topicId:topic
																		  replyTo:replyTo
																		  options:sendOptions
																		  queryId:gif.queryId
																		 resultId:gif.resultId
																	   hideViaBot:YES]
			typedCompletion:nil];
		return;
	}

	TDAnimation *source = gif.animation;
	if (source.animation.identifier <= 0)
		return;
	TDInputAnimation *animation = [[TDInputAnimation alloc] initWithAnimation:[[TDInputFileId alloc] initWithIdentifier:source.animation.identifier]
																	thumbnail:nil
														  addedStickerFileIds:@[]
																	 duration:source.duration
																		width:source.width
																	   height:source.height];
	TDInputMessageAnimation *content = [[TDInputMessageAnimation alloc] initWithAnimation:animation
																				  caption:TGMessagesPlainFormattedText(@"")
																	showCaptionAboveMedia:NO
																			   hasSpoiler:NO];
	[self sendFunction:[[TDSendMessage alloc] initWithChatId:chatId
													 topicId:topic
													 replyTo:replyTo
													 options:sendOptions
												 replyMarkup:nil
										 inputMessageContent:content]
		typedCompletion:nil];
}

@end
