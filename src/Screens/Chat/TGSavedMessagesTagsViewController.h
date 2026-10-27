#import "TGTableScreenController.h"

@interface TGSavedMessagesTagsViewController : TGTableScreenController

@property (nonatomic, assign) int64_t topicId;

@property (nonatomic, copy) NSString *topicTitle;

- (instancetype)initWithTopicId:(int64_t)topicId;

@end
