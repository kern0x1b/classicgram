#import "TGMessageTopic.h"
#import "TDLib.h"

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
		return [[TDMessageTopicForum alloc] initWithForumTopicId:(int32_t)threadId].jsonRepresentation;
	return [[TDMessageTopicThread alloc] initWithMessageThreadId:threadId].jsonRepresentation;
}

NSDictionary *TGTopicDictionary(int64_t threadId, int64_t directMessagesTopicId, int64_t savedTopicId,
	BOOL chatIsForum) {
	if (directMessagesTopicId != 0)
		return [[TDMessageTopicDirectMessages alloc] initWithDirectMessagesChatTopicId:directMessagesTopicId].jsonRepresentation;
	if (savedTopicId != 0)
		return [[TDMessageTopicSavedMessages alloc] initWithSavedMessagesTopicId:savedTopicId].jsonRepresentation;
	return TGMessageTopicDictionary(threadId, chatIsForum);
}

NSDictionary *TGSendTopicDictionary(int64_t threadId, int64_t directMessagesTopicId,
	int64_t __unused savedTopicId, BOOL chatIsForum) {
	if (directMessagesTopicId != 0)
		return TGTopicDictionary(0, directMessagesTopicId, 0, chatIsForum);
	return TGMessageTopicDictionary(threadId, chatIsForum);
}
