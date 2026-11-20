#import "TGChatEventsSpamController.h"

@interface TGChatEventsSpamViewController : TGChatEventsSpamController

@property (nonatomic, copy) void (^completion)(NSArray *reportedMessageIds);

- (instancetype)initWithEntries:(NSArray *)entries chatId:(int64_t)chatId;

@end
