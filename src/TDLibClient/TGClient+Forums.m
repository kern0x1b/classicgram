#import "TGClient+Forums.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+TypedAnswer.h"
#import "TGForumsDerivation.h"
#import "TDLib.h"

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
	return [self effectiveMutedForChat:[self chatForId:chatId]];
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
				completion:(void (^)(NSArray *, TDForumTopics *, NSInteger, TDError *))completion {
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
			if (!topic.info)
				continue;
			[out addObject:topic];
			[self cacheForumTopicNotificationSettingsFromTopic:topic chatId:chatId];
		}
		NSLog(@"TGClient: %lu forum topics of %d",
			(unsigned long)out.count, result.totalCount);
		completion(out, out.count ? result : nil, result.totalCount, nil);
	}];
}

- (void)forumTopicRowsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray *, TDError *))completion {
	[self forumTopicsForChat:chatId query:nil offsetDate:0 offsetMessageId:0
			   offsetTopicId:0
					   limit:100
				  completion:^(NSArray *topics, TDForumTopics *page, NSInteger total, TDError *error) {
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
				  completion:^(NSArray *topics, TDForumTopics *page, NSInteger total, TDError *error) {
					  if (completion)
						  completion(topics, error);
				  }];
}

- (void)forumTopic:(int32_t)topicId
			inChat:(int64_t)chatId
		completion:(void (^)(TDForumTopic *, TDError *))completion {
	TDGetForumTopic *request = [[TDGetForumTopic alloc] initWithChatId:chatId forumTopicId:topicId];
	[self sendFunction:request typedCompletion:^(TDForumTopic *topic, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		if (!topic.info) {
			completion(nil, TGForumsFailure(@"Forum topic has no info"));
			return;
		}
		[self cacheForumTopicNotificationSettingsFromTopic:topic chatId:chatId];
		completion(topic, nil);
	}];
}

#pragma mark - create and edit

- (NSArray *)forumTopicIconColors {
	return @[ @(0x6FB9F0), @(0xFFD67E), @(0xCB86DB),
		@(0x8EEE98), @(0xFF93B2), @(0xFB6F5F) ];
}

#pragma mark - per-topic housekeeping

- (void)unpinAllMessagesInForumTopicInChat:(int64_t)chatId
									 topic:(int32_t)topicId
								completion:(void (^)(TDError *))completion {
	[self runForumOk:[[TDUnpinAllForumTopicMessages alloc] initWithChatId:chatId forumTopicId:topicId]
		  completion:completion];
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

- (void)viewAsTopicsForChat:(int64_t)chatId
				 completion:(void (^)(BOOL viewAsTopics, TDError *error))completion {
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, error);
			return;
		}
		completion(chat.viewAsTopics, nil);
	}];
}

- (void)setViewAsTopics:(BOOL)viewAsTopics
				forChat:(int64_t)chatId
			 completion:(void (^)(TDError *error))completion {
	[self tdToggleChatViewAsTopicsWithChatId:chatId viewAsTopics:viewAsTopics completion:^(TDOk *result, TDError *error) {
		if (completion)
			completion(error);
	}];
}

@end
