#import <Foundation/Foundation.h>

@class TDFunction;

NS_ASSUME_NONNULL_BEGIN

@interface TGPendingFunction : NSObject

@property (nonatomic, strong, readonly) TDFunction *function;
@property (nonatomic, copy, readonly, nullable) NSString *extra;

+ (instancetype)pendingWithFunction:(TDFunction *)function extra:(nullable NSString *)extra;

@end

NS_ASSUME_NONNULL_END
