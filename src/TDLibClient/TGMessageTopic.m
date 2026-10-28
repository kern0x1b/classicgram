#import "TGMessageTopic.h"
#import "TDMessageTopic.h"
#import "TDMessageTopicDirectMessages.h"
#import "TDMessageTopicForum.h"
#import "TDMessageTopicSavedMessages.h"
#import "TDMessageTopicThread.h"

TDMessageTopic *TGTopicMessageTopic(int64_t threadId, int64_t directMessagesTopicId,
	int64_t savedTopicId, BOOL chatIsForum) {
	if (directMessagesTopicId != 0)
		return [[TDMessageTopicDirectMessages alloc] initWithDirectMessagesChatTopicId:directMessagesTopicId];
	if (savedTopicId != 0)
		return [[TDMessageTopicSavedMessages alloc] initWithSavedMessagesTopicId:savedTopicId];
	if (threadId == 0)
		return nil;
	if (chatIsForum)
		return [[TDMessageTopicForum alloc] initWithForumTopicId:(int32_t)threadId];
	return [[TDMessageTopicThread alloc] initWithMessageThreadId:threadId];
}

NSDictionary *TGMessageTopicDictionary(int64_t threadId, BOOL chatIsForum) {
	if (threadId == 0)
		return nil;
	if (chatIsForum)
		return @{@"@type" : @"messageTopicForum",
			@"forum_topic_id" : @((int32_t)threadId)};
	return @{@"@type" : @"messageTopicThread",
		@"message_thread_id" : @(threadId)};
}

NSDictionary *TGTopicDictionary(int64_t threadId, int64_t directMessagesTopicId, int64_t savedTopicId,
	BOOL chatIsForum) {
	if (directMessagesTopicId != 0)
		return @{@"@type" : @"messageTopicDirectMessages",
			@"direct_messages_chat_topic_id" : @(directMessagesTopicId)};
	if (savedTopicId != 0)
		return @{@"@type" : @"messageTopicSavedMessages",
			@"saved_messages_topic_id" : @(savedTopicId)};
	return TGMessageTopicDictionary(threadId, chatIsForum);
}

NSDictionary *TGSendTopicDictionary(int64_t threadId, int64_t directMessagesTopicId,
	int64_t __unused savedTopicId, BOOL chatIsForum) {
	if (directMessagesTopicId != 0)
		return TGTopicDictionary(0, directMessagesTopicId, 0, chatIsForum);
	return TGMessageTopicDictionary(threadId, chatIsForum);
}
