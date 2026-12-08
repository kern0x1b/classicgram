#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TGMessagePresentation;

NSUInteger TGIndexOfMessageWithId(NSArray<TGMessagePresentation *> *messages, int64_t messageId);

NS_ASSUME_NONNULL_END
