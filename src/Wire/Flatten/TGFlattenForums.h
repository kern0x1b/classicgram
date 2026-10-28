#import <Foundation/Foundation.h>

@class TDForumTopic;
@class TDForumTopicInfo;
@class TDMessageSender;

NS_ASSUME_NONNULL_BEGIN

NSString *TGForumsMessagePreview(NSDictionary * _Nullable message);
NSDictionary * _Nullable TGForumsFlattenTopic(TDForumTopic * _Nullable topic, int64_t chatId);
NSDictionary * _Nullable TGForumsFlattenTopicInfo(TDForumTopicInfo * _Nullable info, int64_t chatId);
NSNumber *TGForumsSenderId(TDMessageSender * _Nullable sender);
BOOL TGForumsSenderIsChat(TDMessageSender * _Nullable sender);

NS_ASSUME_NONNULL_END
