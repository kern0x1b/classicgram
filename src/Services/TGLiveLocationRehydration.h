#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TGMessagePresentation;

int64_t TGOwnActiveLiveLocationMessageId(NSArray<TGMessagePresentation *> *messages, NSTimeInterval now);

NS_ASSUME_NONNULL_END
