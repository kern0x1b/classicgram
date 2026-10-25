#import <Foundation/Foundation.h>

@class TDObject;

NS_ASSUME_NONNULL_BEGIN

@interface TGInboxUpdate : NSObject

@property (nonatomic, readonly, strong) NSDictionary *raw;
@property (nonatomic, readonly, nullable) TDObject *typed;

- (instancetype)initWithRaw:(NSDictionary *)raw typed:(nullable TDObject *)typed;

@end

NS_ASSUME_NONNULL_END
