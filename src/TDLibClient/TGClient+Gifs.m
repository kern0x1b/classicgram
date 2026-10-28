#import "TGClient+Private.h"
#import "TGMessageReply.h"
#import "TGClient+Gifs.h"
#import "TGClient+Stickers.h"
#import "TGFlattenGifs.h"
#import "TGFlattenMessages.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"

static BOOL TGGifChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

static NSArray *TGGifArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSDictionary *TGGifDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGGifString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static NSNumber *TGGifNumber(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:[value longLongValue]];
	return @0;
}

@implementation TGClient (Gifs)

#pragma mark - the saved list

- (void)savedGifsWithCompletion:(void (^)(NSArray *))completion {
	[self request:@{@"@type" : @"getSavedAnimations"} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (id entry in TGGifArray(result[@"animations"])) {
			NSDictionary *flat = TGFlattenAnimation(entry);
			if (flat)
				[out addObject:flat];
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
	[self request:@{
		@"@type" : @"addSavedAnimation",
		@"animation" : @{@"@type" : @"inputFileId", @"id" : @(fileId)},
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

- (void)unsaveGifWithFileId:(long long)fileId completion:(void (^)(BOOL))completion {
	if (fileId <= 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self request:@{
		@"@type" : @"removeSavedAnimation",
		@"animation" : @{@"@type" : @"inputFileId", @"id" : @(fileId)},
	} completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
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
	[self request:@{@"@type" : @"getOption",
		@"name" : @"animation_search_bot_username"}
		completion:^(NSDictionary *result) {
			NSString *username = TGGifString(result[@"value"]);
			if (!username.length) {
				if (completion)
					completion(0);
				return;
			}
			[self request:@{@"@type" : @"searchPublicChat", @"username" : username}
				completion:^(NSDictionary *chat) {
					if (TGResultIsError(chat)) {
						if (completion)
							completion(0);
						return;
					}
					NSDictionary *type = TGGifDict(chat[@"type"]);
					int64_t userId = [TGGifNumber(type[@"user_id"]) longLongValue];
					if (userId == 0)
						userId = [TGGifNumber(chat[@"id"]) longLongValue];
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
		[self request:@{
			@"@type" : @"getInlineQueryResults",
			@"bot_user_id" : @(botUserId),
			@"chat_id" : @0,
			@"query" : query ?: @"",
			@"offset" : offset ?: @"",
		} completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(nil, @"");
				return;
			}
			NSNumber *queryId = TGGifNumber(result[@"inline_query_id"]);
			NSMutableArray *out = [NSMutableArray array];
			for (id entry in TGGifArray(result[@"results"])) {
				NSDictionary *item = TGGifDict(entry);
				if (![TGGifString(item[@"@type"])
						isEqualToString:@"inlineQueryResultAnimation"])
					continue;
				NSDictionary *flat = TGFlattenAnimation(item[@"animation"]);
				if (!flat)
					continue;
				NSMutableDictionary *gif = [flat mutableCopy];
				gif[@"queryId"] = queryId;
				gif[@"resultId"] = TGGifString(item[@"id"]) ?: @"";
				if ([TGGifString(item[@"title"]) length] > 0)
					gif[@"title"] = TGGifString(item[@"title"]);
				[out addObject:gif];
			}
			completion(out, TGGifString(result[@"next_offset"]) ?: @"");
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

- (void)sendGif:(NSDictionary *)gif
		 toChat:(int64_t)chatId
		 thread:(int64_t)threadId
directMessagesTopic:(int64_t)directMessagesTopicId
	 savedTopic:(int64_t)savedTopicId
		replyTo:(int64_t)replyToId
		options:(NSDictionary *)options {
	if (![gif isKindOfClass:[NSDictionary class]])
		return;

	NSString *resultId = TGGifString(gif[@"resultId"]);
	NSNumber *queryId = [gif[@"queryId"] isKindOfClass:[NSNumber class]]
		? gif[@"queryId"]
		: nil;

	TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, 0, TGGifChatIsForum(self, chatId));
	TDInputMessageReplyTo *replyTo = TGMessagesReplyTo(replyToId, nil, nil, 0);
	TDMessageSendOptions *sendOptions = TGMsgSendOptions(options);
	if (resultId.length > 0 && [queryId longLongValue] != 0) {
		[self sendFunction:[[TDSendInlineQueryResultMessage alloc] initWithChatId:chatId
																		  topicId:topic
																		  replyTo:replyTo
																		  options:sendOptions
																		  queryId:[queryId longLongValue]
																		 resultId:resultId
																	   hideViaBot:YES]
			typedCompletion:nil];
		return;
	}

	long long fileId = [gif[@"fileId"] longLongValue];
	if (fileId <= 0)
		return;
	TDInputAnimation *animation = [[TDInputAnimation alloc] initWithAnimation:[[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId]
																	thumbnail:nil
														  addedStickerFileIds:@[]
																	 duration:[gif[@"duration"] intValue]
																		width:[gif[@"width"] intValue]
																	   height:[gif[@"height"] intValue]];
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
