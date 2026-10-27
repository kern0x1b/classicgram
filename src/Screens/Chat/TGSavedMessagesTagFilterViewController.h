#import "TGTableScreenController.h"

@interface TGSavedMessagesTagFilterViewController : TGTableScreenController

- (instancetype)initWithTagEmoji:(NSString *)emoji topicId:(int64_t)topicId title:(NSString *)title;

- (instancetype)initWithTagCustomEmojiId:(int64_t)customEmojiId topicId:(int64_t)topicId title:(NSString *)title;

@end
