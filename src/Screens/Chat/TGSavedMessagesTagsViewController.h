#import "TGSavedMessagesTagsScreenController.h"

@interface TGSavedMessagesTagsViewController : TGSavedMessagesTagsScreenController

@property (nonatomic, assign) int64_t topicId;

@property (nonatomic, copy) NSString *topicTitle;

- (instancetype)initWithTopicId:(int64_t)topicId;

@end
