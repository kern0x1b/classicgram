#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TGCallHistoryItem;

@interface TGCallHistoryGroup : NSObject

@property (nonatomic, readonly, copy) NSArray<TGCallHistoryItem *> *calls;
@property (nonatomic, readonly) TGCallHistoryItem *newest;
@property (nonatomic, readonly) int64_t userId;
@property (nonatomic, readonly) int64_t chatId;
@property (nonatomic, copy, nullable) NSString *name;

- (instancetype)initWithFirstCall:(TGCallHistoryItem *)call;

- (BOOL)continuesWithItem:(TGCallHistoryItem *)call;

- (void)appendItem:(TGCallHistoryItem *)call;

@end

NS_ASSUME_NONNULL_END
