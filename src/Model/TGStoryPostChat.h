#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryPostChat : NSObject

@property (nonatomic, readonly, assign) int64_t chatId;
@property (nonatomic, readonly, copy) NSString *title;

- (instancetype)initWithChatId:(int64_t)chatId title:(NSString *)title;

@end

NS_ASSUME_NONNULL_END
