#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTopicRowData : NSObject <TGTableSlotData>

@property (nonatomic, assign, readonly) int32_t topicId;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *preview;
@property (nonatomic, assign, readonly) BOOL previewIsClosed;
@property (nonatomic, copy, readonly) NSString *date;
@property (nonatomic, copy, readonly) NSString *badgeText;
@property (nonatomic, assign, readonly) BOOL pinned;
@property (nonatomic, assign, readonly) BOOL muted;
@property (nonatomic, strong, readonly) UIImage *avatar;

+ (instancetype)dataForTopic:(NSDictionary *)topic topicId:(int32_t)topicId avatar:(UIImage *)avatar;

@end
