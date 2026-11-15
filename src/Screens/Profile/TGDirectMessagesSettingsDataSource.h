#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsBridge.h"

@interface TGDirectMessagesSettingsDataSource : NSObject <TGDirectMessagesSettingsBridge>

@property (nonatomic, assign) BOOL messagesEnabled;
@property (nonatomic, assign) NSInteger starCount;
@property (nonatomic, assign) int64_t topicsChatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, assign) NSInteger commissionPercent;
@property (nonatomic, copy) void (^onChange)(BOOL enabled, NSInteger starCount, void (^completion)(BOOL ok));
@property (nonatomic, copy) void (^onOpenTopics)(void);
@property (nonatomic, copy) dispatch_block_t screenChanged;

@end
