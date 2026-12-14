#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryHiddenPoster : NSObject

@property (nonatomic, readonly, assign) int64_t senderId;
@property (nonatomic, readonly, assign) BOOL isChat;
@property (nonatomic, readonly, copy) NSString *name;

- (instancetype)initWithSenderId:(int64_t)senderId isChat:(BOOL)isChat name:(nullable NSString *)name;

@end

NS_ASSUME_NONNULL_END
