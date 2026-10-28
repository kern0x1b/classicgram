#import "TGClient+Forums.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+TypedAnswer.h"
#import "TGChatNotificationDraft.h"
#import "TGFlattenForums.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDChatNotificationSettings.h"
#import "TDFile.h"
#import "TDForumTopic.h"
#import "TDForumTopicIcon.h"
#import "TDForumTopicInfo.h"
#import "TDForumTopics.h"
#import "TDMessage.h"
#import "TDMessageLink.h"
#import "TDMessages.h"
#import "TDMessageSourceForumTopicHistory.h"
#import "TDSticker.h"
#import "TDStickerFullType.h"
#import "TDStickerFullTypeCustomEmoji.h"
#import "TDStickers.h"
#import "TDThumbnail.h"
#import "TDCreateForumTopic.h"
#import "TDDeleteForumTopic.h"
#import "TDEditForumTopic.h"
#import "TDGetForumTopic.h"
#import "TDGetForumTopicDefaultIcons.h"
#import "TDGetForumTopicHistory.h"
#import "TDGetForumTopicLink.h"
#import "TDGetForumTopics.h"
#import "TDReadAllForumTopicMentions.h"
#import "TDReadAllForumTopicPollVotes.h"
#import "TDReadAllForumTopicReactions.h"
#import "TDSetForumTopicNotificationSettings.h"
#import "TDSetPinnedForumTopics.h"
#import "TDToggleForumTopicIsClosed.h"
#import "TDToggleForumTopicIsPinned.h"
#import "TDToggleGeneralForumTopicIsHidden.h"
#import "TDToggleSupergroupIsForum.h"
#import "TDUnpinAllForumTopicMessages.h"
#import "TDViewMessages.h"

static TDError *TGForumsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static NSString *TGForumsTopicSettingsKey(int64_t chatId, int32_t topicId) {
	return [NSString stringWithFormat:@"%lld:%d", chatId, topicId];
}

@implementation TGClient (Forums)

- (void)cacheForumTopicNotificationSettingsForChat:(int64_t)chatId
											 topic:(int32_t)topicId
										 useDefault:(BOOL)useDefault
											muteFor:(long long)muteFor {
	if (!topicId)
		return;
	self.topicNotificationSettingsByKey[TGForumsTopicSettingsKey(chatId, topicId)] = @{
		@"useDefaultMuteFor" : @(useDefault),
		@"muteFor" : @(muteFor),
	};
}

- (void)cacheForumTopicNotificationSettingsFromTopic:(TDForumTopic *)topic chatId:(int64_t)chatId {
	int32_t topicId = topic.info.forumTopicId;
	if (!topicId)
		return;
	[self cacheForumTopicNotificationSettingsForChat:chatId
												topic:topicId
										   useDefault:topic.notificationSettings.useDefaultMuteFor
											  muteFor:topic.notificationSettings.muteFor];
}

- (BOOL)isForumTopicMuted:(int32_t)topicId inChat:(int64_t)chatId {
	if (!topicId)
		return NO;
	NSDictionary *settings = self.topicNotificationSettingsByKey[TGForumsTopicSettingsKey(chatId, topicId)];
	if (!settings)
		return NO;
	if (![settings[@"useDefaultMuteFor"] boolValue])
		return [settings[@"muteFor"] longLongValue] > 0;
	return [self effectiveMutedForChatInfo:[self chatInfoForId:chatId]];
}

- (void)runForumOk:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

#pragma mark - listing

- (void)forumTopicsForChat:(int64_t)chatId
					 query:(NSString *)query
				offsetDate:(NSInteger)offsetDate
		   offsetMessageId:(int64_t)offsetMessageId
			 offsetTopicId:(int32_t)offsetTopicId
					 limit:(NSInteger)limit
				completion:(void (^)(NSArray *, NSDictionary *, NSInteger, TDError *))completion {
	if (limit <= 0)
		limit = 100;
	TDGetForumTopics *request = [[TDGetForumTopics alloc] initWithChatId:chatId
																   query:query ?: @""
															  offsetDate:(int32_t)offsetDate
														 offsetMessageId:offsetMessageId
													  offsetForumTopicId:offsetTopicId
																   limit:(int32_t)limit];
	[self sendFunction:request typedCompletion:^(TDForumTopics *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], nil, 0, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray arrayWithCapacity:result.topics.count];
		for (TDForumTopic *topic in result.topics) {
			NSDictionary *flat = TGForumsFlattenTopic(topic, chatId);
			if (flat) {
				[out addObject:flat];
				[self cacheForumTopicNotificationSettingsFromTopic:topic chatId:chatId];
			}
		}
		NSDictionary *next = nil;
		if (out.count)
			next = @{
				@"date" : @(result.nextOffsetDate),
				@"messageId" : @(result.nextOffsetMessageId),
				@"topicId" : @(result.nextOffsetForumTopicId),
			};
		NSLog(@"TGClient: %lu forum topics of %d",
			(unsigned long)out.count, result.totalCount);
		completion(out, next, result.totalCount, nil);
	}];
}

- (void)forumTopicRowsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray *, TDError *))completion {
	[self forumTopicsForChat:chatId query:nil offsetDate:0 offsetMessageId:0
			   offsetTopicId:0
					   limit:100
				  completion:^(NSArray *topics, NSDictionary *next, NSInteger total, TDError *error) {
					  if (completion)
						  completion(topics, error);
				  }];
}

- (void)searchForumTopicsInChat:(int64_t)chatId
						  query:(NSString *)query
					 completion:(void (^)(NSArray *, TDError *))completion {
	[self forumTopicsForChat:chatId query:query offsetDate:0 offsetMessageId:0
			   offsetTopicId:0
					   limit:100
				  completion:^(NSArray *topics, NSDictionary *next, NSInteger total, TDError *error) {
					  if (completion)
						  completion(topics, error);
				  }];
}

- (void)forumTopic:(int32_t)topicId
			inChat:(int64_t)chatId
		completion:(void (^)(NSDictionary *, TDError *))completion {
	TDGetForumTopic *request = [[TDGetForumTopic alloc] initWithChatId:chatId forumTopicId:topicId];
	[self sendFunction:request typedCompletion:^(TDForumTopic *topic, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		NSDictionary *flat = TGForumsFlattenTopic(topic, chatId);
		if (!flat) {
			completion(nil, TGForumsFailure(@"Forum topic has no info"));
			return;
		}
		[self cacheForumTopicNotificationSettingsFromTopic:topic chatId:chatId];
		completion(flat, nil);
	}];
}

- (void)forumTopicHistoryForChat:(int64_t)chatId
						   topic:(int32_t)topicId
					 fromMessage:(int64_t)fromMessageId
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *, TDError *))completion {
	if (limit <= 0)
		limit = 50;
	TDGetForumTopicHistory *request = [[TDGetForumTopicHistory alloc] initWithChatId:chatId
																		forumTopicId:topicId
																	   fromMessageId:fromMessageId
																			  offset:0
																			   limit:(int32_t)limit];
	[self sendFunction:request typedCompletion:^(TDMessages *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], error);
			return;
		}
		NSMutableArray *out = [NSMutableArray arrayWithCapacity:result.messages.count];
		for (TDMessage *message in [[result.messages reverseObjectEnumerator] allObjects]) {
			[out addObject:@{
				@"id" : @(message.identifier),
				@"text" : TGForumsMessagePreview(message.rawJSON),
				@"date" : @(message.date),
				@"outgoing" : @(message.isOutgoing),
				@"senderId" : TGForumsSenderId(message.senderId),
				@"senderIsChat" : @(TGForumsSenderIsChat(message.senderId)),
			}];
		}
		completion(out, nil);
	}];
}

#pragma mark - create and edit

- (NSArray *)forumTopicIconColors {
	return @[ @(0x6FB9F0), @(0xFFD67E), @(0xCB86DB),
		@(0x8EEE98), @(0xFF93B2), @(0xFB6F5F) ];
}

- (void)createForumTopicInChat:(int64_t)chatId
						  name:(NSString *)name
					 iconColor:(NSInteger)iconColor
				   iconEmojiId:(int64_t)iconEmojiId
					completion:(void (^)(NSDictionary *, TDError *))completion {
	TDForumTopicIcon *icon = [[TDForumTopicIcon alloc] initWithColor:(int32_t)iconColor
													   customEmojiId:iconEmojiId];
	TDCreateForumTopic *request = [[TDCreateForumTopic alloc] initWithChatId:chatId
																		name:name ?: @""
															  isNameImplicit:NO
																		icon:icon];
	[self sendFunction:request typedCompletion:^(TDForumTopicInfo *info, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		NSDictionary *flat = TGForumsFlattenTopicInfo(info, chatId);
		if (!flat) {
			completion(nil, TGForumsFailure(@"Created forum topic has no info"));
			return;
		}
		completion(flat, nil);
	}];
}

- (void)editForumTopicInChat:(int64_t)chatId
					   topic:(int32_t)topicId
						name:(NSString *)name
				  changeIcon:(BOOL)changeIcon
				 iconEmojiId:(int64_t)iconEmojiId
				  completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDEditForumTopic alloc] initWithChatId:chatId
												forumTopicId:topicId
														name:name ?: @""
										 editIconCustomEmoji:changeIcon
										   iconCustomEmojiId:changeIcon ? iconEmojiId : 0]
		  completion:completion];
}

- (void)setForumTopicInChat:(int64_t)chatId
					  topic:(int32_t)topicId
					 closed:(BOOL)closed
				 completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDToggleForumTopicIsClosed alloc] initWithChatId:chatId
														   forumTopicId:topicId
															   isClosed:closed]
		  completion:completion];
}

- (void)setGeneralForumTopicInChat:(int64_t)chatId
							hidden:(BOOL)hidden
						completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDToggleGeneralForumTopicIsHidden alloc] initWithChatId:chatId
																	  isHidden:hidden]
		  completion:completion];
}

- (void)setForumTopicInChat:(int64_t)chatId
					  topic:(int32_t)topicId
					 pinned:(BOOL)pinned
				 completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDToggleForumTopicIsPinned alloc] initWithChatId:chatId
														   forumTopicId:topicId
															   isPinned:pinned]
		  completion:completion];
}

- (void)setPinnedForumTopicsInChat:(int64_t)chatId
						  topicIds:(NSArray *)topicIds
						completion:(void (^)(TDError *))completion {
	NSMutableArray *ids = [NSMutableArray array];
	if ([topicIds isKindOfClass:NSArray.class]) {
		for (id one in topicIds) {
			if ([one isKindOfClass:NSNumber.class])
				[ids addObject:@([one intValue])];
		}
	}
	[self runForumOk:[[TDSetPinnedForumTopics alloc] initWithChatId:chatId forumTopicIds:ids]
		  completion:completion];
}

- (void)deleteForumTopicInChat:(int64_t)chatId
						 topic:(int32_t)topicId
					completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDDeleteForumTopic alloc] initWithChatId:chatId forumTopicId:topicId]
		  completion:completion];
}

#pragma mark - per-topic housekeeping

- (void)setForumTopicInChat:(int64_t)chatId
					  topic:(int32_t)topicId
				   mutedFor:(NSInteger)seconds
				 completion:(void (^)(TDError *))completion {
	BOOL useDefault = seconds < 0;
	__weak typeof(self) weakSelf = self;
	TDGetForumTopic *request = [[TDGetForumTopic alloc] initWithChatId:chatId forumTopicId:topicId];
	[self sendFunction:request typedCompletion:^(TDForumTopic *topic, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:topic.notificationSettings];
		if (!draft) {
			if (completion)
				completion(TGForumsFailure(@"Forum topic has no notification settings"));
			return;
		}
		draft.useDefaultMuteFor = useDefault;
		draft.muteFor = useDefault ? 0 : (int32_t)seconds;
		[strongSelf runForumOk:[[TDSetForumTopicNotificationSettings alloc] initWithChatId:chatId
																			forumTopicId:topicId
																	notificationSettings:draft.settings]
					completion:completion];
	}];
}

- (void)markForumTopicReadInChat:(int64_t)chatId
						   topic:(int32_t)topicId
					  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReadAllForumTopicMentions alloc] initWithChatId:chatId forumTopicId:topicId]
		typedCompletion:nil];
	[self sendFunction:[[TDReadAllForumTopicReactions alloc] initWithChatId:chatId forumTopicId:topicId]
		typedCompletion:nil];
	[self sendFunction:[[TDReadAllForumTopicPollVotes alloc] initWithChatId:chatId forumTopicId:topicId]
		typedCompletion:nil];
	__weak typeof(self) weakSelf = self;
	TDGetForumTopic *request = [[TDGetForumTopic alloc] initWithChatId:chatId forumTopicId:topicId];
	[self sendFunction:request typedCompletion:^(TDForumTopic *topic, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		int64_t messageId = topic.lastMessage.identifier;
		if (!messageId) {
			if (completion)
				completion(nil);
			return;
		}
		TDMessageSourceForumTopicHistory *source = [[TDMessageSourceForumTopicHistory alloc] init];
		[strongSelf runForumOk:[[TDViewMessages alloc] initWithChatId:chatId
														   messageIds:@[ @(messageId) ]
															   source:source
															forceRead:YES]
					completion:completion];
	}];
}

- (void)unpinAllMessagesInForumTopicInChat:(int64_t)chatId
									 topic:(int32_t)topicId
								completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDUnpinAllForumTopicMessages alloc] initWithChatId:chatId forumTopicId:topicId]
		  completion:completion];
}

- (void)forumTopicLinkInChat:(int64_t)chatId
					   topic:(int32_t)topicId
				  completion:(void (^)(NSString *, TDError *))completion {
	TDGetForumTopicLink *request = [[TDGetForumTopicLink alloc] initWithChatId:chatId forumTopicId:topicId];
	[self sendFunction:request typedCompletion:^(TDMessageLink *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		if (!result.link.length) {
			completion(nil, TGForumsFailure(@"Forum topic link is empty"));
			return;
		}
		completion(result.link, nil);
	}];
}

#pragma mark - icons

- (void)forumTopicDefaultIconsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetForumTopicDefaultIcons alloc] init] typedCompletion:^(TDStickers *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], error);
			return;
		}
		NSMutableArray *out = [NSMutableArray arrayWithCapacity:result.stickers.count];
		for (TDSticker *sticker in result.stickers) {
			int64_t emojiId = 0;
			if (sticker.fullType.kind == TDStickerFullTypeKindStickerFullTypeCustomEmoji)
				emojiId = ((TDStickerFullTypeCustomEmoji *)sticker.fullType).customEmojiId;
			[out addObject:@{
				@"emojiId" : @(emojiId),
				@"emoji" : sticker.emoji,
				@"thumbFileId" : @(sticker.thumbnail.file.identifier),
				@"fileId" : @(sticker.sticker.identifier),
			}];
		}
		completion(out, nil);
	}];
}

#pragma mark - forum mode

- (void)setSupergroup:(int64_t)supergroupId
			  isForum:(BOOL)isForum
			  hasTabs:(BOOL)hasTabs
		   completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDToggleSupergroupIsForum alloc] initWithSupergroupId:supergroupId
																	isForum:isForum
																hasForumTabs:hasTabs]
		  completion:completion];
}

@end
