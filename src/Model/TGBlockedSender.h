#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGBlockedSender : NSObject

@property (nonatomic, readonly) int64_t senderId;
@property (nonatomic, readonly) BOOL isChat;
@property (nonatomic, readonly, nullable) NSString *name;
@property (nonatomic, readonly, nullable) NSString *username;

- (instancetype)initWithSenderId:(int64_t)senderId
						  isChat:(BOOL)isChat
							name:(nullable NSString *)name
						username:(nullable NSString *)username;

@end

NS_ASSUME_NONNULL_END
