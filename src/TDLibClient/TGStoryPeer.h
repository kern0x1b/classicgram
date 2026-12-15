#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryPeer : NSObject

@property (nonatomic, assign, readonly) int64_t identifier;
@property (nonatomic, assign, readonly) BOOL isChat;
@property (nonatomic, copy, readonly) NSString *name;

+ (instancetype)peerWithIdentifier:(int64_t)identifier isChat:(BOOL)isChat name:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
