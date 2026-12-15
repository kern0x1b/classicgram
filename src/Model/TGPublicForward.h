#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGPublicForward : NSObject

@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, assign, readonly) int32_t date;
@property (nonatomic, assign, readonly) int32_t views;
@property (nonatomic, copy, readonly, nullable) NSString *title;

+ (instancetype)forwardWithChatId:(int64_t)chatId date:(int32_t)date views:(int32_t)views title:(nullable NSString *)title;

@end

NS_ASSUME_NONNULL_END
