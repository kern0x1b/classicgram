#import "TDLib.h"
#import "TGChatNotificationDraft.h"
#import "TGForumTopicService.h"

@implementation TGForumTopicService

+ (void)markForumTopicReadWithChatId:(int64_t)chatId forumTopicId:(int32_t)forumTopicId completion:(void (^)(TDError *error))completion {
	[self readAllForumTopicMentionsWithChatId:chatId forumTopicId:forumTopicId completion:nil];
	[self readAllForumTopicReactionsWithChatId:chatId forumTopicId:forumTopicId completion:nil];
	[self readAllForumTopicPollVotesWithChatId:chatId forumTopicId:forumTopicId completion:nil];
	[self forumTopicWithChatId:chatId forumTopicId:forumTopicId completion:^(TDForumTopic *topic, TDError *error) {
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
		[self viewMessagesWithChatId:chatId messageIds:@[ @(messageId) ] source:source forceRead:YES completion:^(__unused TDOk *ok, TDError *viewError) {
			if (completion)
				completion(viewError);
		}];
	}];
}

+ (void)setForumTopicMutedWithChatId:(int64_t)chatId forumTopicId:(int32_t)forumTopicId seconds:(NSInteger)seconds completion:(void (^)(TDError *error))completion {
	BOOL useDefault = seconds < 0;
	[self forumTopicWithChatId:chatId forumTopicId:forumTopicId completion:^(TDForumTopic *topic, TDError *error) {
		if (error) {
			completion(error);
			return;
		}
		TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:topic.notificationSettings];
		if (!draft) {
			completion([[TDError alloc] initWithCode:400 message:@"Forum topic has no notification settings"]);
			return;
		}
		draft.useDefaultMuteFor = useDefault;
		draft.muteFor = useDefault ? 0 : (int32_t)seconds;
		[self setForumTopicNotificationSettingsWithChatId:chatId forumTopicId:forumTopicId notificationSettings:draft.settings completion:^(__unused TDOk *ok, TDError *setError) {
			completion(setError);
		}];
	}];
}

@end
