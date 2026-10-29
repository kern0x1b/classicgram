#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;

@interface TGMessagePresentation : NSObject

@property (nonatomic, readonly) TDMessage *message;
@property (nonatomic, readonly, copy) NSDictionary *flat;

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat;
+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat;

@end

NS_ASSUME_NONNULL_END
