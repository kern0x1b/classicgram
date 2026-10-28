#import <Foundation/Foundation.h>

@class TDMessageTopic;

TDMessageTopic * _Nullable TGTopicMessageTopic(int64_t threadId, int64_t directMessagesTopicId,
	int64_t savedTopicId, BOOL chatIsForum);
NSDictionary *TGMessageTopicDictionary(int64_t threadId, BOOL chatIsForum);
NSDictionary *TGTopicDictionary(int64_t threadId, int64_t directMessagesTopicId, int64_t savedTopicId,
	BOOL chatIsForum);
NSDictionary *TGSendTopicDictionary(int64_t threadId, int64_t directMessagesTopicId,
	int64_t savedTopicId, BOOL chatIsForum);
