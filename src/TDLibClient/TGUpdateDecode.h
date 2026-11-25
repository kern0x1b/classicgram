#import <Foundation/Foundation.h>

@class TDUpdate;

NS_ASSUME_NONNULL_BEGIN

@interface TGInboxItem : NSObject

- (instancetype)initWithRaw:(NSDictionary *)raw typed:(nullable TDUpdate *)typed prepared:(BOOL)prepared;

@property (nonatomic, strong, readonly) NSDictionary *raw;
@property (nonatomic, strong, readonly, nullable) TDUpdate *typed;
@property (nonatomic, assign, readonly) BOOL prepared;

@end

TDUpdate * _Nullable TGUpdateForRouting(NSDictionary *obj, BOOL *isUpdate);
TGInboxItem *TGPrepareInboxItem(NSDictionary *obj);

NS_ASSUME_NONNULL_END
