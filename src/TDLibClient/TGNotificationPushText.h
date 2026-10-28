#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDNotification;
@class TDPushMessageContent;

int32_t TGNotificationForumTopicId(TDNotification *notification);

NSString *TGPushNotificationText(TDPushMessageContent *content, NSString *actorName);
BOOL TGPushNotificationIsSelfNarrating(TDPushMessageContent *content);

NS_ASSUME_NONNULL_END
