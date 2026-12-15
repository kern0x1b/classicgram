#import <Foundation/Foundation.h>

@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

@protocol TGMediaItemRecord <NSObject>

@property (nonatomic, readonly, strong, nullable) TDMessage *message;

@end

NS_ASSUME_NONNULL_END
