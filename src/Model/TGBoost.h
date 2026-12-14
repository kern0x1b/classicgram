#import <Foundation/Foundation.h>

@class TDChatBoostSource;

NS_ASSUME_NONNULL_BEGIN

@interface TGBoost : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly) NSInteger count;
@property (nonatomic, readonly, nullable) TDChatBoostSource *source;
@property (nonatomic, readonly, copy, nullable) NSString *name;
@property (nonatomic, readonly) int64_t userId;
@property (nonatomic, readonly) BOOL isUnclaimed;

- (instancetype)initWithIdentifier:(NSString *)identifier
							 count:(NSInteger)count
							source:(nullable TDChatBoostSource *)source
							  name:(nullable NSString *)name;

+ (int64_t)userIdOfSource:(nullable TDChatBoostSource *)source;

@end

NS_ASSUME_NONNULL_END
