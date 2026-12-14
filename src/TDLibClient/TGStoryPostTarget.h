#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryPostTarget : NSObject

@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, copy, readonly) NSString *title;

+ (instancetype)targetWithChatId:(int64_t)chatId title:(NSString *)title;

@end

NS_ASSUME_NONNULL_END
