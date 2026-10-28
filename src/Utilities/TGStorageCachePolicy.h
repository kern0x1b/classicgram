#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStorageCachePolicy : NSObject

@property (nonatomic, assign, readonly) long long maxBytes;
@property (nonatomic, assign, readonly) NSInteger ttlSeconds;
@property (nonatomic, copy, readonly) NSArray<NSNumber *> *excludedChatIds;

+ (instancetype)unlimited;
+ (instancetype)policyWithMaxBytes:(long long)maxBytes
						ttlSeconds:(NSInteger)ttlSeconds
				   excludedChatIds:(NSArray<NSNumber *> *)excludedChatIds;
+ (instancetype)policyFromStoredValue:(nullable NSDictionary *)stored;

- (NSDictionary *)storedValue;

@end

NS_ASSUME_NONNULL_END
