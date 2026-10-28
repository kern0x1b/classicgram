#import <Foundation/Foundation.h>

@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

NSArray<TDMessage *> *TGHistoryMergeMessages(NSArray<TDMessage *> *first, NSArray<TDMessage *> *second);
NSArray<TDMessage *> *TGHistoryOldestFirst(NSArray<TDMessage *> *newestFirst, NSInteger limit);

NS_ASSUME_NONNULL_END
