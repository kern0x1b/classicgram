#import <Foundation/Foundation.h>

@class TDNetworkStatistics;

@interface TGNetworkUsageBucket : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) long long bytes;

- (instancetype)initWithTitle:(NSString *)title bytes:(long long)bytes;

@end

@interface TGNetworkUsage : NSObject

@property (nonatomic, assign, readonly) long long sent;
@property (nonatomic, assign, readonly) long long received;
@property (nonatomic, assign, readonly) long long callsSent;
@property (nonatomic, assign, readonly) long long callsReceived;
@property (nonatomic, assign, readonly) int32_t sinceDate;
@property (nonatomic, copy, readonly) NSArray<TGNetworkUsageBucket *> *mediaBuckets;
@property (nonatomic, copy, readonly) NSArray<TGNetworkUsageBucket *> *networkBuckets;

+ (nullable instancetype)usageFromStatistics:(TDNetworkStatistics *)statistics;

@end
