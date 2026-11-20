#import "TGSavedMessagesTagFilterController.h"

@interface TGSavedMessagesTagFilterViewController : TGSavedMessagesTagFilterController

- (instancetype)initWithTagEmoji:(NSString *)emoji topicId:(int64_t)topicId title:(NSString *)title;

- (instancetype)initWithTagCustomEmojiId:(int64_t)customEmojiId topicId:(int64_t)topicId title:(NSString *)title;

@end
