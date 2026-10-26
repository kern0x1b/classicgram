#import "TGTableScreenController.h"

@interface TGTopicInfoController : TGTableScreenController

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) int32_t topicId;
@property (nonatomic, copy) NSString *topicName;
@property (nonatomic, assign) BOOL canPinMessages;

@end
