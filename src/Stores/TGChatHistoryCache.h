#import <Foundation/Foundation.h>

extern const NSInteger TGChatHistoryCacheFormat;

@interface TGChatHistoryCache : NSObject

+ (instancetype)shared;

- (instancetype)initWithDirectory:(NSString *)directory;

- (NSArray *)messagesForChat:(int64_t)chatId thread:(int64_t)threadId;
- (void)setMessages:(NSArray *)messages forChat:(int64_t)chatId thread:(int64_t)threadId;
- (void)persist;
- (void)clear;
- (void)setAccountScope:(NSString *)accountScope;

// YES once the disk load for the current scope has been applied (on the main thread).
@property (nonatomic, readonly, getter=isLoaded) BOOL loaded;

@end
