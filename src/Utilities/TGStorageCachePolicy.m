#import "TGStorageCachePolicy.h"

@interface TGStorageCachePolicy ()

@property (nonatomic, assign, readwrite) long long maxBytes;
@property (nonatomic, assign, readwrite) NSInteger ttlSeconds;
@property (nonatomic, copy, readwrite) NSArray<NSNumber *> *excludedChatIds;

@end

@implementation TGStorageCachePolicy

+ (instancetype)unlimited {
	return [self policyWithMaxBytes:-1 ttlSeconds:-1 excludedChatIds:@[]];
}

+ (instancetype)policyWithMaxBytes:(long long)maxBytes
						ttlSeconds:(NSInteger)ttlSeconds
				   excludedChatIds:(NSArray<NSNumber *> *)excludedChatIds {
	TGStorageCachePolicy *policy = [[TGStorageCachePolicy alloc] init];
	policy.maxBytes = maxBytes;
	policy.ttlSeconds = ttlSeconds;
	policy.excludedChatIds = excludedChatIds;
	return policy;
}

+ (instancetype)policyFromStoredValue:(nullable NSDictionary *)stored {
	NSNumber *maxBytes = stored[@"maxBytes"];
	NSNumber *ttlSeconds = stored[@"ttlSeconds"];
	NSArray<NSNumber *> *excluded = stored[@"excludedChatIds"];
	if (!maxBytes || !ttlSeconds || !excluded)
		return [self unlimited];
	return [self policyWithMaxBytes:maxBytes.longLongValue
						 ttlSeconds:ttlSeconds.integerValue
					excludedChatIds:excluded];
}

- (NSDictionary *)storedValue {
	return @{
		@"maxBytes" : @(self.maxBytes),
		@"ttlSeconds" : @(self.ttlSeconds),
		@"excludedChatIds" : self.excludedChatIds,
	};
}

@end
